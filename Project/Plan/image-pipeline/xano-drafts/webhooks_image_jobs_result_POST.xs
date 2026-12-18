// Gateway callback for story page and cover images. Verified by HMAC (gateway_to_xano_hmac), idempotent by image_jobs_id + attempt.
query "image_jobs/result" verb=POST {
  api_group = "webhooks"

  input {
  }

  stack {
    util.get_raw_input {
      encoding = "none"
      exclude_middleware = false
    } as $raw

    var $headers {
      value = $env.$http_headers
    }

    // --- 1. Verify signature and timestamp, parse the body ---
    api.lambda {
      code = """
          const crypto = require("crypto");
          const raw = $var.raw;
          let ts = null;
          let sig = null;
          const take = (name, value) => {
            const n = String(name).trim().toLowerCase();
            if (n === "x-tomale-timestamp") ts = String(value).trim();
            if (n === "x-tomale-signature") sig = String(value).trim();
          };
          const h = $var.headers;
          if (Array.isArray(h)) {
            for (const line of h) {
              const s = String(line);
              const i = s.indexOf(":");
              if (i > 0) take(s.slice(0, i), s.slice(i + 1));
            }
          } else if (h && typeof h === "object") {
            for (const k of Object.keys(h)) take(k, Array.isArray(h[k]) ? h[k][0] : h[k]);
          }
          if (!ts || !sig || typeof raw !== "string") return { ok: false, code: "INVALID_SIGNATURE" };
          const t = Number(ts);
          const nowSecs = Math.floor(Date.now() / 1000);
          if (!Number.isFinite(t) || Math.abs(nowSecs - t) > 300) return { ok: false, code: "STALE_TIMESTAMP" };
          const expected = crypto.createHmac("sha256", $env.gateway_to_xano_hmac).update(ts + "." + raw, "utf8").digest("hex");
          const a = Buffer.from(expected, "utf8");
          const b = Buffer.from(sig.toLowerCase(), "utf8");
          if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return { ok: false, code: "INVALID_SIGNATURE" };
          let body = null;
          try {
            body = JSON.parse(raw);
          } catch (e) {
            return { ok: false, code: "VALIDATION_FAILED" };
          }
          if (!body || typeof body !== "object" || !Number.isInteger(body.image_jobs_id) || !Number.isInteger(body.attempt)) {
            return { ok: false, code: "VALIDATION_FAILED" };
          }
          return { ok: true, code: "ok", body: body };
        """
      timeout = 10
    } as $verify

    precondition ($verify.ok || $verify.code != "STALE_TIMESTAMP") {
      error_type = "unauthorized"
      error = "STALE_TIMESTAMP"
      payload = {code: "STALE_TIMESTAMP"}
    }

    precondition ($verify.ok || $verify.code != "VALIDATION_FAILED") {
      error_type = "badrequest"
      error = "VALIDATION_FAILED"
      payload = {code: "VALIDATION_FAILED"}
    }

    precondition ($verify.ok) {
      error_type = "unauthorized"
      error = "INVALID_SIGNATURE"
      payload = {code: "INVALID_SIGNATURE"}
    }

    var $cb {
      value = $verify.body
    }

    var $now {
      value = now
    }

    // --- 2. Find the job; ignore unknown, stale-attempt or already-complete callbacks ---
    db.get image_jobs {
      field_name = "id"
      field_value = $cb.image_jobs_id
    } as $job

    conditional {
      if ($job == null || $job.attempt != $cb.attempt || $job.status == "complete" || ($job.job_type != "page-image" && $job.job_type != "cover-image")) {
        return {
          value = {ok: true, ignored: true}
        }
      }
    }

    db.get "instant stories" {
      field_name = "id"
      field_value = $job.instant_stories_id
    } as $story

    // The executor run must belong to this job
    db.get executor_runs {
      field_name = "id"
      field_value = $cb.executor_runs_id
    } as $run

    var $run_ok {
      value = $run != null && $run.image_jobs_id == $job.id
    }

    var $gateway_result {
      value = {
        status    : $cb.status
        provider  : $cb.provider
        model     : $cb.model
        timings   : $cb.timings
        moderation: $cb.moderation
        error     : $cb.error
      }
    }

    conditional {
      // --- 3. Complete: store the S3 key, close the job, record usage, recount ---
      if ($cb.status == "complete") {
        conditional {
          if ($job.job_type == "page-image") {
            db.edit "instant story pages" {
              field_name = "id"
              field_value = $job.instant_story_pages_id
              enforce_hidden_fields = false
              data = {image_s3_key: $cb.storage.s3_key, last_modified_at: now}
            } as $page_updated
          }

          else {
            db.edit "instant stories" {
              field_name = "id"
              field_value = $job.instant_stories_id
              enforce_hidden_fields = false
              data = {cover_image_s3_key: $cb.storage.s3_key, last_modified_at: now}
            } as $cover_updated
          }
        }

        db.edit image_jobs {
          field_name = "id"
          field_value = $job.id
          enforce_hidden_fields = false
          data = {
            status          : "complete"
            locked_until    : now
            last_modified_at: now
          }
        } as $job_complete

        conditional {
          if ($run_ok) {
            db.edit executor_runs {
              field_name = "id"
              field_value = $run.id
              enforce_hidden_fields = false
              data = {
                status        : "success"
                completed_at  : now
                gateway_result: $gateway_result
              }
            } as $run_success
          }
        }

        conditional {
          if ($cb.usage != null) {
            db.add token_usage {
              enforce_hidden_fields = false
              data = {
                users_id          : $story.users_id
                entity            : "instant_story"
                entity_id         : $job.instant_stories_id
                image_jobs_id     : $job.id
                type              : "story_image"
                input_tokens      : $cb.usage.input_tokens
                output_tokens     : $cb.usage.output_tokens
                estimated_cost_usd: $cb.usage.estimated_cost_usd
                provider          : $cb.provider
                model             : $cb.model
                result            : "success"
                attempt_number    : $job.attempt
                created_at        : now
                completed_at      : now
              }
            } as $usage_success
          }
        }

        db.query "instant story pages" {
          where = $db.instant_story_pages.instant_stories_id == $job.instant_stories_id && $db.instant_story_pages.image == null && $db.instant_story_pages.image_s3_key == null
          return = {type: "count"}
        } as $pages_without_images

        db.edit "instant stories" {
          field_name = "id"
          field_value = $job.instant_stories_id
          enforce_hidden_fields = false
          data = {images_remaining: $pages_without_images}
          output = ["id", "images_remaining"]
        } as $image_count_update

        function.run "ai pipeline/story_completion_check" {
          runtime_mode = "async-shared"
          input = {id: $job.instant_stories_id}
        } as $completion_check
      }

      // --- 4. Retryable failure ---
      elseif ($cb.status == "error_retry") {
        var $retry_secs {
          value = $env.image_retry_base_backoff_seconds|to_int
        }

        conditional {
          if ($cb.error != null && $cb.error.retry_after_seconds != null && ($cb.error.retry_after_seconds|to_int) > $retry_secs) {
            var.update $retry_secs {
              value = $cb.error.retry_after_seconds|to_int
            }
          }
        }

        db.edit image_jobs {
          field_name = "id"
          field_value = $job.id
          enforce_hidden_fields = false
          data = {
            status          : "error_retry"
            priority        : $job.priority|add:10
            retry_at        : $now|add_secs_to_timestamp:$retry_secs
            locked_until    : now
            last_modified_at: now
          }
        } as $job_retry

        conditional {
          if ($run_ok) {
            db.edit executor_runs {
              field_name = "id"
              field_value = $run.id
              enforce_hidden_fields = false
              data = {
                status         : "error"
                completed_at   : now
                executor_result: $cb.error
                gateway_result : $gateway_result
              }
            } as $run_retry
          }
        }

        conditional {
          if ($cb.usage != null) {
            db.add token_usage {
              enforce_hidden_fields = false
              data = {
                users_id          : $story.users_id
                entity            : "instant_story"
                entity_id         : $job.instant_stories_id
                image_jobs_id     : $job.id
                type              : "story_image"
                input_tokens      : $cb.usage.input_tokens
                output_tokens     : $cb.usage.output_tokens
                estimated_cost_usd: $cb.usage.estimated_cost_usd
                provider          : $cb.provider
                model             : $cb.model
                result            : "error"
                attempt_number    : $job.attempt
                created_at        : now
                completed_at      : now
              }
            } as $usage_retry
          }
        }
      }

      // --- 5. Terminal failure ---
      elseif ($cb.status == "error_terminal") {
        db.edit image_jobs {
          field_name = "id"
          field_value = $job.id
          enforce_hidden_fields = false
          data = {
            status          : "error_terminal"
            locked_until    : now
            last_modified_at: now
          }
        } as $job_terminal

        conditional {
          if ($run_ok) {
            db.edit executor_runs {
              field_name = "id"
              field_value = $run.id
              enforce_hidden_fields = false
              data = {
                status         : "error"
                completed_at   : now
                executor_result: $cb.error
                gateway_result : $gateway_result
              }
            } as $run_terminal
          }
        }

        conditional {
          if ($cb.usage != null) {
            db.add token_usage {
              enforce_hidden_fields = false
              data = {
                users_id          : $story.users_id
                entity            : "instant_story"
                entity_id         : $job.instant_stories_id
                image_jobs_id     : $job.id
                type              : "story_image"
                input_tokens      : $cb.usage.input_tokens
                output_tokens     : $cb.usage.output_tokens
                estimated_cost_usd: $cb.usage.estimated_cost_usd
                provider          : $cb.provider
                model             : $cb.model
                result            : "error"
                attempt_number    : $job.attempt
                created_at        : now
                completed_at      : now
              }
            } as $usage_terminal
          }
        }

        // Safeguarding: flag the account when moderation says so
        conditional {
          if ($cb.error != null && $cb.error.code == "MODERATION_BLOCKED" && $cb.moderation != null && $cb.moderation.enforcement == "flag_account") {
            api.lambda {
              code = """
                  const m = $var.cb.moderation || {};
                  const labels = Array.isArray(m.rekognition_labels) ? m.rekognition_labels : [];
                  const defects = m.judge && Array.isArray(m.judge.defects) ? m.judge.defects : [];
                  return labels.concat(defects).map((x) => String(x));
                """
              timeout = 10
            } as $categories

            db.add moderation_flags {
              enforce_hidden_fields = false
              data = {
                users_id            : $story.users_id
                instant_stories_id  : $job.instant_stories_id
                type                : "image"
                kind                : "flag_account"
                categories_triggered: $categories
                enforcement         : "flag_account"
                reason              : $cb.error.message
              }
            } as $flag_added
          }
        }
      }
    }
  }

  response = {ok: true}
  history = 0
}
