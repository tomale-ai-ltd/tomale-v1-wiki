// Merges template with data and returns base64 encoded document or a public URL to a document.
function "docgen/papermill_generate_pdf_cover" {
  input {
    int pdf_jobs_id
    int executor_runs_id
  }

  stack {
    // Fetch pdf job record
    db.get pdf_jobs {
      field_name = "id"
      field_value = $input.pdf_jobs_id
    } as $job
  
    // Fetch executor run record by id
    db.get executor_runs {
      field_name = "id"
      field_value = $input.executor_runs_id
    } as $executor_run
  
    // Ensure executor run exists and matches job id
    precondition ($executor_run != null && $executor_run.pdf_jobs_id == $input.pdf_jobs_id) {
      error_type = "badrequest"
      error = "Precondition failed: executor_run not found or pdf_jobs_id mismatch"
    }
  
    // Mark executor run started
    db.edit executor_runs {
      field_name = "id"
      field_value = $executor_run.id
      enforce_hidden_fields = false
      data = {started_at: now}
    } as $run_start
  
    var $result {
      value = {}
        |set:"pdf_jobs_id":$job.id
        |set:"async_job_id":$executor_run.async_job_id
        |set:"ok":false
        |set:"retryable":false
        |set:"error_code":null
        |set:"error_message":null
    }
  
    db.get "store orders" {
      field_name = "id"
      field_value = $job.store_orders_id
    } as $order
  
    db.get users {
      field_name = "id"
      field_value = $order.users_id
      output = ["id", "test_mode"]
    } as $user
  
    db.get products {
      field_name = "id"
      field_value = $order.products_id
    } as $product
  
    db.get "instant stories" {
      field_name = "id"
      field_value = $order.instant_stories_id
      output = [
        "id"
        "title"
        "subtitle"
        "synopsis"
        "instant_story_pages_id"
        "characters_id"
        "theme_id"
        "artwork_style_id"
        "users_id"
        "total_pages"
        "cover_image.url"
        "cover_image_s3_key"
      ]
    
      addon = [
        {
          name  : "users"
          output: ["full_name"]
          input : {users_id: $output.users_id}
          as    : "users_id"
        }
        {
          name  : "themes"
          output: ["name", "description", "google_font"]
          input : {themes_id: $output.theme_id}
          as    : "theme_id"
        }
      ]
    } as $story
  
    // SIGNED COVER: S3 cover key becomes a CloudFront signed URL (1 hour; Papermill fetches during the call)
    var $signed {
      value = {}
    }
  
    conditional {
      if ($story.cover_image_s3_key != null && $story.cover_image_s3_key != "") {
        function.run "media/sign_keys" {
          input = {keys: [$story.cover_image_s3_key]}
        } as $signed_urls
      
        var.update $signed {
          value = $signed_urls
        }
      }
    }
  
    api.lambda {
      code = """
          const out = Object.assign({}, $var.story);
          const key = typeof out.cover_image_s3_key === "string" && out.cover_image_s3_key !== "" ? out.cover_image_s3_key : null;
          delete out.cover_image_s3_key;
          if (key && $var.signed && $var.signed[key]) out.cover_image = { url: $var.signed[key] };
          return out;
        """
      timeout = 10
    } as $story_signed
  
    var.update $story {
      value = $story_signed
    }
  
    api.lambda {
      code = """
        // Turn the whole thing into JSON text
        const jsonString = JSON.stringify($var.story);
        
        // Wrap in <data> tag for Papermill
        const pressData = `<press><data type="json">${jsonString}</data></press>`;
        
        // Return the string
        return pressData;
        """
      timeout = 10
    } as $press_params
  
    var $use_test_pdf {
      value = false
    }
  
    conditional {
      if ($user != null) {
        conditional {
          if ($env.pdf_force_success == "true" && $user.test_mode) {
            var.update $use_test_pdf {
              value = true
            }
          }
        }
      }
    }
  
    conditional {
      if ($use_test_pdf) {
        // IMAGE UPLOAD
        group {
          stack {
            storage.create_file_resource {
              filename = "test-cover.pdf"
              filedata = "https://api.tomale.ai/vault/DAw-8wjr/NfrvHLn8a0i9daKKKrIKNBdj6zc/Y5PxNA../test-cover.pdf"
            } as $test_file_resource
          
            storage.create_attachment {
              value = $test_file_resource
              access = "public"
              filename = ""
            } as $test_attachment_pdf
          
            db.edit "store orders" {
              field_name = "id"
              field_value = $order.id
              enforce_hidden_fields = false
              data = {last_modified_at: now, cover_pdf: $test_attachment_pdf}
            } as $order_updated
          
            db.edit pdf_jobs {
              field_name = "id"
              field_value = $job.id
              enforce_hidden_fields = false
              data = {
                status          : "complete"
                last_modified_at: now
                locked_until    : now
              }
            } as $job_attempt
          
            var.update $result {
              value = $result|set:"ok":true
            }
          
            db.edit executor_runs {
              field_name = "id"
              field_value = $executor_run.id
              enforce_hidden_fields = false
              data = {
                status         : "success"
                api_request    : {}|set:"request":({}|set:"type":"test")
                api_response   : {}|set:"request":({}|set:"type":"test")
                executor_result: $result
                completed_at   : now
              }
            } as $exec_run_1
          }
        }
      }
    
      else {
        var $api_status {
          value = 0
        }
      
        try_catch {
          try {
            api.request {
              url = "https://api.papermill.io/v2/pdf?draft=true&template_id=%s"
                |sprintf:$product.papermill_template_id_cover
              method = "POST"
              params = $press_params
              headers = []
                |push:"Content-Type: text/xml"
                |push:("X-API-Key: %s"|sprintf:$env.papermill_api_key)
              timeout = 300
            } as $api
          
            var.update $api_status {
              value = $api.response.status
            }
          
            // FORMAT ERROR RESPONSE
            conditional {
              // RETRY
              if ($api_status == 429 || ($api_status >= 500 && $api_status <= 599)) {
                var.update $result {
                  value = {}
                    |set:"ok":false
                    |set:"retryable":true
                    |set:"error_code":$api_status
                    |set:"error_message":"error_retryable"
                }
              }
            
              // FATAL - PLATFORM ERROR
              elseif ($api_status == 400 || $api_status == 401 || $api_status == 402 || $api_status == 403) {
                var.update $result {
                  value = {}
                    |set:"ok":false
                    |set:"retryable":false
                    |set:"error_code":$api_status
                    |set:"error_message":"error_terminal"
                }
              }
            }
          }
        
          catch {
            // FORMAT ERROR RESPONSE
            conditional {
              // RETRY
              if ($api_status == 429 || ($api_status >= 500 && $api_status <= 599)) {
                db.edit pdf_jobs {
                  field_name = "id"
                  field_value = $job.id
                  enforce_hidden_fields = false
                  data = {
                    status          : "queued"
                    priority        : $var.job.priority + 10
                    last_modified_at: now
                    locked_until    : now
                    retry_at        : `$now|add_secs_to_timestamp:60`
                  }
                } as $job_attempt
              
                var.update $result {
                  value = {}
                    |set:"ok":false
                    |set:"retryable":true
                    |set:"error_code":$api_status
                    |set:"error_message":"error_retryable"
                }
              }
            
              // FATAL - PLATFORM ERROR
              elseif ($api_status == 400 || $api_status == 401 || $api_status == 402 || $api_status == 403) {
                db.edit pdf_jobs {
                  field_name = "id"
                  field_value = $job.id
                  enforce_hidden_fields = false
                  data = {status: "error_terminal", last_modified_at: now}
                } as $job_attempt
              
                var.update $result {
                  value = {}
                    |set:"ok":false
                    |set:"retryable":false
                    |set:"error_code":$api_status
                    |set:"error_message":"error_terminal"
                }
              }
            
              // FATAL - FUNCTION ERROR
              elseif ($error.code == "ERROR_FATAL") {
                var.update $result {
                  value = {}
                    |set:"ok":false
                    |set:"retryable":false
                    |set:"error_code":$api_status
                    |set:"error_message":"error_terminal"
                }
              }
            }
          }
        }
      
        conditional {
          if ($api_status >= 200 && $api_status <= 299) {
            var.update $result {
              value = $result|set:"ok":true
            }
          }
        }
      }
    }
  
    conditional {
      // success
      if ($result.ok) {
        // IMAGE UPLOAD
        group {
          stack {
            storage.create_file_resource {
              filename = `$var.order.order_number | concat:"-cover" | concat:".pdf"`
              filedata = $api.response.result
            } as $file_resource
          
            storage.create_attachment {
              value = $file_resource
              access = "public"
              filename = $story.title|concat:".pdf":""
            } as $attachment_pdf
          
            db.edit "store orders" {
              field_name = "id"
              field_value = $order.id
              enforce_hidden_fields = false
              data = {last_modified_at: now, cover_pdf: $attachment_pdf}
            } as $order_updated
          
            db.edit pdf_jobs {
              field_name = "id"
              field_value = $job.id
              enforce_hidden_fields = false
              data = {
                status          : "complete"
                last_modified_at: now
                locked_until    : now
              }
            } as $job_attempt
          
            db.edit executor_runs {
              field_name = "id"
              field_value = $executor_run.id
              enforce_hidden_fields = false
              data = {
                status         : "success"
                api_request    : {url: $api.request.url, method: $api.request.method}
                api_response   : {status: $api.response.status}
                executor_result: $result
                completed_at   : now
              }
            } as $exec_run_1
          }
        }
      }
    
      // retry
      elseif ($result.ok == false && $result.retryable) {
        db.edit pdf_jobs {
          field_name = "id"
          field_value = $job.id
          enforce_hidden_fields = false
          data = {
            status          : "error_retry"
            priority        : $var.job.priority + 10
            last_modified_at: now
            locked_until    : now
            retry_at        : `$now|add_secs_to_timestamp:60`
          }
        } as $job_attempt
      
        db.edit executor_runs {
          field_name = "id"
          field_value = $executor_run.id
          enforce_hidden_fields = false
          data = {
            status         : "error"
            api_request    : {url: $api.request.url, method: $api.request.method}
            api_response   : {status: $api.response.status}
            executor_result: $result
            completed_at   : now
          }
        } as $exec_run_1
      }
    
      // terminal
      elseif ($result.ok == false && $result.retryable == false) {
        db.edit pdf_jobs {
          field_name = "id"
          field_value = $job.id
          enforce_hidden_fields = false
          data = {status: "error_terminal", last_modified_at: now}
        } as $job_attempt
      
        db.edit executor_runs {
          field_name = "id"
          field_value = $executor_run.id
          enforce_hidden_fields = false
          data = {
            status         : "error"
            api_request    : {url: $api.request.url, method: $api.request.method}
            api_response   : {status: $api.response.status}
            executor_result: $result
            completed_at   : now
          }
        } as $exec_run_1
      }
    }
  }

  response = {result: $result}
  history = 0
}