function "ai pipeline/image_worker_tick" {
  input {
    int batch_size?
    int max_loops?
  }

  stack {
    // KILL SWITCH - disable image generation
    precondition ($env.image_workers_enabled == "true") {
      error_type = "accessdenied"
      error = "Access Denied : image generation temporarily disabled"
      payload = {}
        |set:"jobs_claimed":0
        |set:"jobs_processed":0
        |set:"disabled":"true"
    }
  
    // Control Variables
    group {
      stack {
        var $batch {
          value = $input.batch_size
            |to_int
            |first_notempty:($env.image_worker_batch_size|to_int)
        }
      
        var $loops_max {
          value = $input.max_loops
            |to_int
            |first_notempty:($env.image_worker_max_loops|to_int)
        }
      
        var $lease_seconds {
          value = $env.image_worker_lease_seconds|to_int
        }
      
        var $backoff_seconds {
          value = $env.image_retry_base_backoff_seconds|to_int
        }
      
        var $max_running {
          value = $env.image_worker_max_concurrency|to_int
        }
      
        var $next_attempt {
          value = 0
        }
      
        var $now {
          value = now
        }
      
        var $running_count {
          value = 0
        }
      
        var $execs {
          value = []
        }
      }
    }
  
    // Function Counters
    group {
      stack {
        var $total_claimed {
          value = 0
        }
      
        var $total_processed {
          value = 0
        }
      
        var $succeeded {
          value = 0
        }
      
        var $retryable {
          value = 0
        }
      
        var $terminal {
          value = 0
        }
      
        var $loops_run {
          value = 0
        }
      
        var $claimed_job_ids {
          value = []
        }
      }
    }
  
    // Gateway routing: page and cover jobs go to the image gateway when active
    group {
      stack {
        function.run "gateway/route_active" {
          input = {}
        } as $gateway_route
      
        var $gateway_jobs {
          value = []
        }
      }
    }
  
    // Recovery & Concurrency
    group {
      stack {
        db.query image_jobs {
          where = $db.image_jobs.status == "processing" && $db.image_jobs.locked_until <= ($now|timestamp_subtract_seconds:$env.image_reaper_grace_seconds) && $db.image_jobs.attempt < $db.image_jobs.max_attempts
          return = {type: "list"}
        } as $stuck_jobs
      
        foreach ($stuck_jobs) {
          each as $stuck_job {
            db.edit image_jobs {
              field_name = "id"
              field_value = $stuck_job.id
              enforce_hidden_fields = false
              data = {
                status          : "error_retry"
                priority        : $stuck_job.priority|add:10
                attempt         : $stuck_job.attempt|add:1
                last_modified_at: $now
                locked_until    : $now
                retry_at        : $now
              }
            } as $released_job
          }
        }
      
        // Gateway lease expired: release dispatched jobs (attempt unchanged; gateway/dispatch_image_jobs increments it)
        db.query image_jobs {
          where = $db.image_jobs.status == "dispatched" && $db.image_jobs.locked_until <= ($now|timestamp_subtract_seconds:$env.image_reaper_grace_seconds)
          return = {type: "list"}
        } as $expired_dispatched
      
        foreach ($expired_dispatched) {
          each as $expired_job {
            db.edit image_jobs {
              field_name = "id"
              field_value = $expired_job.id
              enforce_hidden_fields = false
              data = {
                status          : "error_retry"
                last_modified_at: $now
                locked_until    : $now
                retry_at        : $now
              }
            } as $released_dispatched
          }
        }
      
        db.query image_jobs {
          where = $db.image_jobs.status == "processing" && $db.image_jobs.locked_until > $now
          return = {type: "count"}
        } as $running_count
      }
    }
  
    // THROTTLE
    conditional {
      if ($running_count >= $max_running) {
        debug.stop {
          value = {}
            |set:"throttled":true
            |set:"running_count":$running_count
            |set:"processed":0
            |set:"claimed":0
        }
      }
    }
  
    // DRAIN LOOP - claims available image_jobs
    for ($loops_max) {
      each as $item {
        function.run "ai pipeline/claim_image_jobs" {
          input = {batch_size: $batch}
        } as $claim_result
      
        var.update $claimed_job_ids {
          value = $claim_result.claimed_jobs
        }
      
        var.update $total_claimed {
          value = $var.total_claimed + ($var.claimed_job_ids|count)
        }
      
        var.update $loops_run {
          value = $var.loops_run + 1
        }
      
        conditional {
          if ($claim_result.claimed_count == 0) {
            break
          }
        }
      
        // JOB PROCESSING - triggers image generation
        foreach ($claimed_job_ids) {
          each as $job_id {
            db.get image_jobs {
              field_name = "id"
              field_value = $job_id
            } as $job
          
            // GATEWAY ROUTE: page and cover jobs are collected for the gateway (dispatch owns attempt)
            conditional {
              if ($gateway_route && ($job.job_type == "page-image" || $job.job_type == "cover-image")) {
                var.update $gateway_jobs {
                  value = $gateway_jobs|push:({}|set:"id":$job.id|set:"story":$job.instant_stories_id)
                }
              
                continue
              }
            }
          
            var.update $next_attempt {
              value = $var.job.attempt + 1
            }
          
            conditional {
              if ($next_attempt > $job.max_attempts) {
                db.edit image_jobs {
                  field_name = "id"
                  field_value = $job.id
                  enforce_hidden_fields = false
                  data = {
                    status          : "error_terminal"
                    last_modified_at: now
                    locked_until    : $now
                  }
                } as $error_terminal
              
                var.update $terminal {
                  value = $var.terminal + 1
                }
              
                var.update $total_processed {
                  value = $var.total_processed + 1
                }
              
                continue
              }
            
              else {
                db.edit image_jobs {
                  field_name = "id"
                  field_value = $job.id
                  enforce_hidden_fields = false
                  data = {attempt: $next_attempt, last_modified_at: now}
                } as $job_attempt
              }
            }
          
            conditional {
              if ($job.job_type == "cover-image") {
                // Record queued executor run before dispatch
                db.add executor_runs {
                  enforce_hidden_fields = false
                  data = {
                    executor_name: "executor_cover_image"
                    job_type     : "cover-image"
                    status       : "queued"
                    image_jobs_id: $job.id
                    created_at   : $now
                  }
                } as $executor_run
              
                // Dispatch cover image executor asynchronously
                try_catch {
                  try {
                    // Trigger async cover image generator
                    function.run "ai pipeline/executor_cover_image" {
                      runtime_mode = "async-shared"
                      input = {
                        image_jobs_id   : $job.id
                        executor_runs_id: $executor_run.id
                      }
                    } as $exec
                  
                    // Store async execution id on executor run
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {async_job_id: $exec}
                    } as $updated_executor_run
                  
                    // Add async execution id to output tracking
                    var.update $execs {
                      value = $execs|append:$exec:""
                    }
                  }
                
                  catch {
                    // Update executor run with dispatch failure error
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {
                        status         : "error"
                        completed_at   : now
                        executor_result: {error: "dispatch failed", message: $error.message}
                      }
                    } as $failed_executor_run
                  
                    // Release image job for immediate retry on next tick
                    db.edit image_jobs {
                      field_name = "id"
                      field_value = $job.id
                      enforce_hidden_fields = false
                      data = {
                        status          : "error_retry"
                        locked_until    : now
                        retry_at        : now
                        last_modified_at: now
                      }
                    } as $failed_image_job
                  }
                }
              }
            
              elseif ($job.job_type == "page-image") {
                // Record queued executor run before dispatch
                db.add executor_runs {
                  enforce_hidden_fields = false
                  data = {
                    executor_name: "executor_page_image"
                    job_type     : "page-image"
                    status       : "queued"
                    image_jobs_id: $job.id
                    created_at   : $now
                  }
                } as $executor_run
              
                // Dispatch page image executor asynchronously
                try_catch {
                  try {
                    // Trigger async page image generator
                    function.run "ai pipeline/executor_page_image" {
                      runtime_mode = "async-shared"
                      input = {
                        image_jobs_id   : $job.id
                        executor_runs_id: $executor_run.id
                      }
                    } as $exec
                  
                    // Store async execution id on executor run
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {async_job_id: $exec}
                    } as $updated_executor_run
                  
                    // Add async execution id to output tracking
                    var.update $execs {
                      value = $execs|append:$exec:""
                    }
                  }
                
                  catch {
                    // Update executor run with dispatch failure error
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {
                        status         : "error"
                        completed_at   : now
                        executor_result: {error: "dispatch failed", message: $error.message}
                      }
                    } as $failed_executor_run
                  
                    // Release image job for immediate retry on next tick
                    db.edit image_jobs {
                      field_name = "id"
                      field_value = $job.id
                      enforce_hidden_fields = false
                      data = {
                        status          : "error_retry"
                        locked_until    : now
                        retry_at        : now
                        last_modified_at: now
                      }
                    } as $failed_image_job
                  }
                }
              }
            
              elseif ($job.job_type == "page-audio") {
                // Record queued executor run before dispatch
                db.add executor_runs {
                  data = {
                    executor_name: "executor_page_audio"
                    job_type     : "page-audio"
                    status       : "queued"
                    image_jobs_id: $job.id
                    created_at   : $now
                  }
                } as $executor_run
              
                // Dispatch page audio executor asynchronously
                try_catch {
                  try {
                    // Trigger async page audio generator
                    function.run "ai pipeline/executor_page_audio" {
                      runtime_mode = "async-shared"
                      input = {
                        image_jobs_id   : $job.id
                        executor_runs_id: $executor_run.id
                      }
                    } as $exec
                  
                    // Store async execution id on executor run
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      data = {async_job_id: $exec}
                    } as $updated_executor_run
                  
                    // Add async execution id to output tracking
                    var.update $execs {
                      value = $execs|append:$exec:""
                    }
                  }
                
                  catch {
                    // Update executor run with dispatch failure error
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      data = {
                        status         : "error"
                        completed_at   : now
                        executor_result: {error: "dispatch failed", message: $error.message}
                      }
                    } as $failed_executor_run
                  
                    // Release image job for immediate retry on next tick
                    db.edit image_jobs {
                      field_name = "id"
                      field_value = $job.id
                      data = {
                        status          : "error_retry"
                        locked_until    : now
                        retry_at        : now
                        last_modified_at: now
                      }
                    } as $failed_image_job
                  }
                }
              }
            
              elseif ($job.job_type == "character-image") {
                // Record queued executor run before dispatch
                db.add executor_runs {
                  enforce_hidden_fields = false
                  data = {
                    executor_name: "executor_character_image"
                    job_type     : "character-image"
                    status       : "queued"
                    image_jobs_id: $job.id
                    created_at   : $now
                  }
                } as $executor_run
              
                // Dispatch character image executor asynchronously
                try_catch {
                  try {
                    // Trigger async character image generator
                    function.run "ai pipeline/executor_character_image" {
                      runtime_mode = "async-shared"
                      input = {
                        image_jobs_id   : $job.id
                        executor_runs_id: $executor_run.id
                      }
                    } as $exec
                  
                    // Store async execution id on executor run
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {async_job_id: $exec}
                    } as $updated_executor_run
                  
                    // Add async execution id to output tracking
                    var.update $execs {
                      value = $execs|append:$exec:""
                    }
                  }
                
                  catch {
                    // Update executor run with dispatch failure error
                    db.edit executor_runs {
                      field_name = "id"
                      field_value = $executor_run.id
                      enforce_hidden_fields = false
                      data = {
                        status         : "error"
                        completed_at   : now
                        executor_result: {error: "dispatch failed", message: $error.message}
                      }
                    } as $failed_executor_run
                  
                    // Release image job for immediate retry on next tick
                    db.edit image_jobs {
                      field_name = "id"
                      field_value = $job.id
                      enforce_hidden_fields = false
                      data = {
                        status          : "error_retry"
                        locked_until    : now
                        retry_at        : now
                        last_modified_at: now
                      }
                    } as $failed_image_job
                  }
                }
              }
            }
          }
        }
      }
    }
  
    // GATEWAY DISPATCH: send collected page and cover jobs, per story, max 20 per call
    conditional {
      if (($gateway_jobs|count) > 0) {
        api.lambda {
          code = """
              const byStory = {};
              for (const j of $var.gateway_jobs) {
                const k = String(j.story);
                if (!byStory[k]) byStory[k] = [];
                byStory[k].push(j.id);
              }
              const chunks = [];
              for (const k of Object.keys(byStory)) {
                const ids = byStory[k];
                for (let i = 0; i < ids.length; i += 20) {
                  chunks.push({ story: Number(k), ids: ids.slice(i, i + 20) });
                }
              }
              return chunks;
            """
          timeout = 10
        } as $gateway_chunks
      
        foreach ($gateway_chunks) {
          each as $chunk {
            try_catch {
              try {
                function.run "gateway/dispatch_image_jobs" {
                  input = {
                    image_jobs_ids    : $chunk.ids
                    instant_stories_id: $chunk.story
                  }
                } as $dispatch_result
              }
            
              catch {
              }
            }
          
            // Any job dispatch didn't settle (still "processing") is released for a later tick
            foreach ($chunk.ids) {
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
                        retry_at        : $now|add_secs_to_timestamp:$backoff_seconds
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

  response = {
    runtime_stats: {}|set:"total_claimed":$total_claimed|set:"loops_run":$loops_run
    async_id     : $execs
    gateway_jobs : $gateway_jobs|count
  }
}