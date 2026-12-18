// True when story page and cover images should go to the image gateway: kill switch on and the default page-image record routes to the gateway.
function "gateway/route_active" {
  input {
  }

  stack {
    var $active {
      value = false
    }

    conditional {
      if ($env.image_gateway_enabled == "true") {
        db.query "data models" {
          where = $db.data_models.type == "story-page-image" && $db.data_models.status == "active" && $db.data_models.is_default == true
          sort = {id: "desc"}
          return = {type: "single"}
        } as $default_page_dm

        conditional {
          if ($default_page_dm != null && ($default_page_dm.model_settings|is_object) && ($default_page_dm.model_settings|has:"route") && $default_page_dm.model_settings.route == "tomale_gateway") {
            var.update $active {
              value = true
            }
          }
        }
      }
    }
  }

  response = $active
  history = 0
}
