// Orchestrator function called after story text creation to create image_job records for worker functions to co-ordinate.
function "ai pipeline/orchestrator_story_images" {
  input {
    int id
  }

  stack {
    db.get "instant stories" {
      field_name = "id"
      field_value = $input.id
    } as $story
  
    var $jobs_created {
      value = 0
    }
  
    db.query "instant story pages" {
      where = $db.instant_story_pages.instant_stories_id == $input.id
      return = {type: "list"}
    } as $matching_pages
  
    db.query image_jobs {
      where = $db.image_jobs.instant_stories_id == $story.id && ($db.image_jobs.job_type in ["page-image", "cover-image", "page-audio"])
      sort = {image_jobs.job_type: "asc", image_jobs.id: "asc"}
      return = {type: "list"}
    } as $existing_jobs
  
    array.filter ($existing_jobs) if ($this.job_type == "cover-image") as $existing_cover_job
    conditional {
      if (($existing_cover_job|count) == 0) {
        db.add image_jobs {
          enforce_hidden_fields = false
          data = {
            job_type              : "cover-image"
            status                : "queued"
            instant_stories_id    : $story.id
            instant_story_pages_id: null
            characters_id         : null
            priority              : 100
            attempt               : 0
            max_attempts          : 5
            last_modified_at      : now
            locked_until          : now
            retry_at              : now
          }
        
          output = ["id"]
        } as $image_job_cover_id
      
        var.update $jobs_created {
          value = $var.jobs_created + 1
        }
      }
    }
  
    foreach ($matching_pages) {
      each as $page {
        array.filter ($existing_jobs) if ($this.job_type == "page-image" && $this.instant_story_pages_id == $page.id) as $existing_page_job
        conditional {
          if (($existing_page_job|count) == 0) {
            db.add image_jobs {
              enforce_hidden_fields = false
              data = {
                job_type              : "page-image"
                status                : "queued"
                instant_stories_id    : $story.id
                instant_story_pages_id: $page.id
                characters_id         : null
                priority              : 50
                attempt               : 0
                max_attempts          : 5
                last_modified_at      : now
                locked_until          : now
                retry_at              : now
              }
            } as $image_job_pages
          
            var.update $jobs_created {
              value = $var.jobs_created + 1
            }
          }
        }
      }
    }
  
    // Queue narration audio jobs for pages without existing audio job
    foreach ($matching_pages) {
      each as $page {
        array.filter ($existing_jobs) if ($this.job_type == "page-audio" && $this.instant_story_pages_id == $page.id) as $existing_audio_job
        conditional {
          if (($existing_audio_job|count) == 0) {
            db.add image_jobs {
              data = {
                job_type              : "page-audio"
                status                : "queued"
                instant_stories_id    : $story.id
                instant_story_pages_id: $page.id
                characters_id         : null
                priority              : 60
                attempt               : 0
                max_attempts          : 5
                last_modified_at      : now
                locked_until          : now
                retry_at              : now
              }
            } as $image_job_audio
          
            var.update $jobs_created {
              value = $var.jobs_created + 1
            }
          }
        }
      }
    }
  
    // GATEWAY: send this story's queued page and cover jobs straight to the image gateway (the whole book at once)
    var $gateway_sent {
      value = 0
    }
  
    function.run "gateway/route_active" {
      input = {}
    } as $gateway_route
  
    conditional {
      if ($gateway_route) {
        var $now {
          value = now
        }
      
        db.query image_jobs {
          where = $db.image_jobs.instant_stories_id == $story.id && $db.image_jobs.status == "queued" && ($db.image_jobs.job_type in ["page-image", "cover-image"])
          sort = {image_jobs.priority: "desc", image_jobs.id: "asc"}
          return = {type: "list"}
        } as $gateway_queued
      
        var $gateway_ids {
          value = []
        }
      
        // Claim them first so the worker tick can't pick them up at the same time
        foreach ($gateway_queued) {
          each as $gq {
            db.edit image_jobs {
              field_name = "id"
              field_value = $gq.id
              enforce_hidden_fields = false
              data = {
                status          : "processing"
                locked_until    : $now|add_secs_to_timestamp:($env.image_worker_lease_seconds|to_int)
                last_modified_at: now
              }
            } as $gq_claimed
          
            var.update $gateway_ids {
              value = $gateway_ids|push:$gq.id
            }
          }
        }
      
        api.lambda {
          code = """
              const ids = $var.gateway_ids;
              const chunks = [];
              for (let i = 0; i < ids.length; i += 20) {
                chunks.push(ids.slice(i, i + 20));
              }
              return chunks;
            """
          timeout = 10
        } as $gateway_chunks
      
        foreach ($gateway_chunks) {
          each as $chunk_ids {
            try_catch {
              try {
                function.run "gateway/dispatch_image_jobs" {
                  input = {
                    image_jobs_ids    : $chunk_ids
                    instant_stories_id: $story.id
                  }
                } as $dispatch_result
              
                var.update $gateway_sent {
                  value = $gateway_sent + ($dispatch_result.accepted|to_int)
                }
              }
            
              catch {
              }
            }
          
            // Any job dispatch didn't settle (still "processing") goes back to the worker tick
            foreach ($chunk_ids) {
              each as $gateway_job_id {
                db.get image_jobs {
                  field_name = "id"
                  field_value = $gateway_job_id
                } as $gateway_job_after
              
                conditional {
                  if ($gateway_job_after != null && $gateway_job_after.status == "processing") {
                    db.edit image_jobs {
                      field_name = "id"
                      field_value = $gateway_job_id
                      enforce_hidden_fields = false
                      data = {
                        status          : "error_retry"
                        locked_until    : now
                        retry_at        : now
                        last_modified_at: now
                      }
                    } as $gateway_job_released
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  response = {story_id: $story.id, jobs_created: $jobs_created, gateway_sent: $gateway_sent}
  history = 100
}