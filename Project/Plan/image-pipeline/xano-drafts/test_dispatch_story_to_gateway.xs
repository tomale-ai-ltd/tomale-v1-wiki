// Test only: sends one story's page and cover pictures through the image gateway as fresh jobs. Other stories are untouched. Needs image_gateway_enabled "true".
function "test/dispatch_story_to_gateway" {
  input {
    int instant_stories_id
  }

  stack {
    precondition ($env.image_gateway_enabled == "true") {
      error_type = "accessdenied"
      error = "GATEWAY_DISABLED: turn image_gateway_enabled on first"
      payload = {}|set:"code":"GATEWAY_DISABLED"
    }

    db.get "instant stories" {
      field_name = "id"
      field_value = $input.instant_stories_id
    } as $story

    precondition ($story != null) {
      error_type = "notfound"
      error = "Story not found"
    }

    db.query "instant story pages" {
      where = $db.instant_story_pages.instant_stories_id == $story.id
      sort = {instant_story_pages.page_number: "asc"}
      return = {type: "list"}
      output = ["id"]
    } as $pages

    precondition (($pages|count) >= 1 && ($pages|count) <= 19) {
      error_type = "inputerror"
      error = "INVALID_PAGE_COUNT: 1 to 19 pages (one batch of 20 jobs with the cover)"
      payload = {}|set:"code":"INVALID_PAGE_COUNT"
    }

    var $now {
      value = now
    }

    // Marks the jobs as gateway jobs, so a retry goes back to the gateway (see the worker tick)
    var $marker {
      value = "test-" ~ $story.id
    }

    var $job_ids {
      value = []
    }

    // Fresh jobs, claimed straight away so the worker tick can't pick them up first
    db.add image_jobs {
      enforce_hidden_fields = false
      data = {
        job_type              : "cover-image"
        status                : "processing"
        instant_stories_id    : $story.id
        instant_story_pages_id: null
        characters_id         : null
        priority              : 100
        attempt               : 0
        max_attempts          : 5
        gateway_batch_id      : $marker
        last_modified_at      : now
        locked_until          : $now|add_secs_to_timestamp:($env.image_worker_lease_seconds|to_int)
        retry_at              : now
      }

      output = ["id"]
    } as $cover_job

    var.update $job_ids {
      value = $job_ids|push:$cover_job.id
    }

    foreach ($pages) {
      each as $page {
        db.add image_jobs {
          enforce_hidden_fields = false
          data = {
            job_type              : "page-image"
            status                : "processing"
            instant_stories_id    : $story.id
            instant_story_pages_id: $page.id
            characters_id         : null
            priority              : 50
            attempt               : 0
            max_attempts          : 5
            gateway_batch_id      : $marker
            last_modified_at      : now
            locked_until          : $now|add_secs_to_timestamp:($env.image_worker_lease_seconds|to_int)
            retry_at              : now
          }

          output = ["id"]
        } as $page_job

        var.update $job_ids {
          value = $job_ids|push:$page_job.id
        }
      }
    }

    var $dispatch {
      value = null
    }

    try_catch {
      try {
        function.run "gateway/dispatch_image_jobs" {
          input = {
            image_jobs_ids    : $job_ids
            instant_stories_id: $story.id
          }
        } as $dispatch_result

        var.update $dispatch {
          value = $dispatch_result
        }
      }

      catch {
        var.update $dispatch {
          value = {}|set:"error":$error.message
        }
      }
    }

    // Anything dispatch didn't settle is released; the worker tick re-sends it through the gateway
    foreach ($job_ids) {
      each as $test_job_id {
        db.get image_jobs {
          field_name = "id"
          field_value = $test_job_id
        } as $test_job_after

        conditional {
          if ($test_job_after != null && $test_job_after.status == "processing") {
            db.edit image_jobs {
              field_name = "id"
              field_value = $test_job_id
              enforce_hidden_fields = false
              data = {
                status          : "error_retry"
                locked_until    : now
                retry_at        : $now|add_secs_to_timestamp:($env.image_retry_base_backoff_seconds|to_int)
                last_modified_at: now
              }
            } as $test_job_released
          }
        }
      }
    }
  }

  response = {
    instant_stories_id: $story.id
    jobs              : $job_ids|count
    dispatch          : $dispatch
  }

  history = 0
}
