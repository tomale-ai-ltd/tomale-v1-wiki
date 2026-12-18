// Test only (Postman folder 10): creates four dispatched page jobs and their executor runs on one story, for the callback tests. Jobs have max_attempts 1, so the worker tick can never generate them.
function "test/gateway_callback_fixture" {
  input {
    int instant_stories_id
  }

  stack {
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
      output = ["id", "page_number", "image_s3_key"]
    } as $pages

    precondition (($pages|count) >= 4) {
      error_type = "inputerror"
      error = "FIXTURE_NEEDS_4_PAGES"
      payload = {}|set:"code":"FIXTURE_NEEDS_4_PAGES"
    }

    var $now {
      value = now
    }

    var $fixture {
      value = {}
    }

    // Pages 1 to 4 become the page, retry, terminal and flag fixtures
    api.lambda {
      code = """
          const pages = $var.pages || [];
          const labels = ["page", "retry", "terminal", "flag"];
          return {
            slots: labels.map((label, i) => ({ label: label, page_id: pages[i].id })),
            s3_key: typeof pages[0].image_s3_key === "string" ? pages[0].image_s3_key : ""
          };
        """
      timeout = 10
    } as $plan

    precondition ($plan.s3_key != "") {
      error_type = "inputerror"
      error = "FIXTURE_NEEDS_GATEWAY_STORY: page 1 has no image_s3_key; use a story made through the gateway (e.g. 740)"
      payload = {}|set:"code":"FIXTURE_NEEDS_GATEWAY_STORY"
    }

    foreach ($plan.slots) {
      each as $slot {
        db.add image_jobs {
          data = {
            job_type              : "page-image"
            status                : "dispatched"
            instant_stories_id    : $story.id
            instant_story_pages_id: $slot.page_id
            characters_id         : null
            priority              : 50
            attempt               : 1
            max_attempts          : 1
            gateway_batch_id      : "test-postman-folder-10"
            last_modified_at      : now
            locked_until          : $now|add_secs_to_timestamp:86400
            retry_at              : now
          }

          output = ["id"]
        } as $fixture_job

        db.add executor_runs {
          data = {
            executor_name: "gateway_dispatch"
            job_type     : "page-image"
            status       : "queued"
            image_jobs_id: $fixture_job.id
            created_at   : $now
            started_at   : $now
          }

          output = ["id"]
        } as $fixture_run

        var.update $fixture {
          value = $fixture
            |set:($slot.label ~ "_job"):$fixture_job.id
            |set:($slot.label ~ "_run"):$fixture_run.id
        }
      }
    }

    // A real key already on page 1, so the "complete" test changes nothing visible
    var.update $fixture {
      value = $fixture
        |set:"story":$story.id
        |set:"s3_key":$plan.s3_key
    }
  }

  response = $fixture
  history = 0
}
