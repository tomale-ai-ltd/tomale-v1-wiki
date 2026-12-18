// Update instant story configuration (theme, artwork style, phonics stage)
query "instant_stories/{id}" verb=PATCH {
  api_group = "app"
  auth = "users"

  input {
    // Unique identifier of the instant story
    int id filters=min:1
  
    // Optional updated theme identifier
    int? theme_id?
  
    // Optional updated artwork style identifier
    int? artwork_style_id?
  
    // Optional phonics phase stage identifier (null clears it)
    int? phonics_phase_stage_id?
  
    // Optional flag to clear phonics phase stage
    bool? clear_phonics?
  }

  stack {
    // Determine which inputs were provided in the request
    var $has_theme {
      value = $input.theme_id != null
    }
  
    var $has_style {
      value = $input.artwork_style_id != null
    }
  
    var $has_phonics {
      value = $input.phonics_phase_stage_id != null || $input.clear_phonics === true
    }
  
    // Load the story record
    db.get "instant stories" {
      field_name = "id"
      field_value = $input.id
    } as $story
  
    // Strict parent check so null/missing fails closed as child
    var $is_parent {
      value = $auth.extras.active_profile.is_child === false
    }
  
    // Ownership and active-profile visibility check matching GET /instant_stories/{id}
    precondition ($story != null && $story.users_id == $auth.id && $story.is_deleted != true && ($is_parent || ($auth.extras.active_profile.id != null && $story.user_profiles_id == $auth.extras.active_profile.id))) {
      error_type = "notfound"
      error = "Story not found."
      payload = {code: "STORY_NOT_FOUND", message: "Story not found."}
    }
  
    // Ensure story is still in Draft status
    precondition ($story.status == "Draft") {
      error_type = "inputerror"
      error = "This story is already being made."
      payload = {
        code   : "STORY_NOT_EDITABLE"
        message: "This story is already being made."
      }
    }
  
    // Validate theme if provided (must exist and be active)
    conditional {
      if ($has_theme) {
        db.query themes {
          where = $db.themes.id == $input.theme_id && $db.themes.status == "Active"
          return = {type: "single"}
        } as $theme_check
      
        precondition ($theme_check !== null) {
          error_type = "inputerror"
          error = "That choice isn't available."
          payload = {
            code   : "INVALID_INPUT"
            message: "That choice isn't available."
          }
        }
      }
    }
  
    // Validate artwork style if provided (must exist and be active)
    conditional {
      if ($has_style) {
        db.query "artwork style" {
          where = $db.artwork_style.id == $input.artwork_style_id && $db.artwork_style.status == "Active"
          return = {type: "single"}
        } as $style_check
      
        precondition ($style_check !== null) {
          error_type = "inputerror"
          error = "That choice isn't available."
          payload = {
            code   : "INVALID_INPUT"
            message: "That choice isn't available."
          }
        }
      }
    }
  
    // Validate phonics phase stage if provided and not null (must exist)
    conditional {
      if ($has_phonics && $input.phonics_phase_stage_id !== null) {
        db.query phonics_phase_stage {
          where = $db.phonics_phase_stage.id == $input.phonics_phase_stage_id
          return = {type: "single"}
        } as $phonics_check
      
        precondition ($phonics_check !== null) {
          error_type = "inputerror"
          error = "That choice isn't available."
          payload = {
            code   : "INVALID_INPUT"
            message: "That choice isn't available."
          }
        }
      }
    }
  
    // Update only the inputs sent, plus last_modified_at = now
    db.edit "instant stories" {
      field_name = "id"
      field_value = $story.id
      data = {
        theme_id              : ($has_theme ? $input.theme_id : $story.theme_id)
        artwork_style_id      : ($has_style ? $input.artwork_style_id : $story.artwork_style_id)
        phonics_phase_stage_id: ($input.clear_phonics === true ? null : ($input.phonics_phase_stage_id != null ? $input.phonics_phase_stage_id : $story.phonics_phase_stage_id))
        last_modified_at      : now
      }
    } as $updated_story
  
    // Log event for theme update
    conditional {
      if ($has_theme) {
        function.run "story/log_event" {
          input = {
            instant_stories_id: $story.id
            step              : "theme"
            type              : "theme"
            data              : {id: $input.theme_id}
          }
        } as $log_theme
      }
    }
  
    // Log event for artwork style update
    conditional {
      if ($has_style) {
        function.run "story/log_event" {
          input = {
            instant_stories_id: $story.id
            step              : "style"
            type              : "style"
            data              : {id: $input.artwork_style_id}
          }
        } as $log_style
      }
    }
  
    // Log event for phonics stage update
    conditional {
      if ($has_phonics) {
        function.run "story/log_event" {
          input = {
            instant_stories_id: $story.id
            step              : "phonics"
            type              : "phonics"
            data              : {
            id: ($input.clear_phonics === true ? null : $input.phonics_phase_stage_id)
          }
          }
        } as $log_phonics
      }
    }
  
    // Load full story record with addons to match GET /instant_stories/{id}
    db.get "instant stories" {
      field_name = "id"
      field_value = $story.id
      addon = [
        {
          name  : "themes"
          output: ["id", "name", "description"]
          input : {themes_id: $output.theme_id}
          as    : "theme"
        }
        {
          name  : "artwork_style"
          output: ["id", "name", "description", "Status", "sample_image.url"]
          input : {artwork_style_id: $output.artwork_style_id}
          as    : "artwork_style"
        }
      ]
    } as $story_full
  
    // Fetch pages for this story
    db.query "instant story pages" {
      where = $db.instant_story_pages.instant_stories_id == $story.id
      sort = {instant_story_pages.page_number: "asc"}
      return = {type: "list"}
      output = ["id", "page_number", "text", "image.url", "image_s3_key"]
    } as $story_pages
  
    // SIGNED IMAGES: same as GET /instant_stories/{id}
    api.lambda {
      code = """
          const keys = [];
          const ck = $var.story_full.cover_image_s3_key;
          if (typeof ck === "string" && ck !== "") keys.push(ck);
          for (const p of ($var.story_pages || [])) {
            if (p && typeof p.image_s3_key === "string" && p.image_s3_key !== "") keys.push(p.image_s3_key);
          }
          return keys;
        """
      timeout = 10
    } as $image_keys
  
    var $signed {
      value = {}
    }
  
    conditional {
      if (($image_keys|count) > 0) {
        function.run "media/sign_keys" {
          input = {keys: $image_keys}
        } as $signed_urls
      
        var.update $signed {
          value = $signed_urls
        }
      }
    }
  
    api.lambda {
      code = """
          const signed = $var.signed || {};
          const pages = ($var.story_pages || []).map((p) => {
            const out = Object.assign({}, p);
            const key = typeof p.image_s3_key === "string" && p.image_s3_key !== "" ? p.image_s3_key : null;
            delete out.image_s3_key;
            if (key && signed[key]) out.image = { url: signed[key] };
            return out;
          });
          const ck = $var.story_full.cover_image_s3_key;
          const coverNative = $var.story_full.cover_image && typeof $var.story_full.cover_image === "object" ? ($var.story_full.cover_image.url || null) : null;
          const coverUrl = typeof ck === "string" && ck !== "" && signed[ck] ? signed[ck] : coverNative;
          return { pages: pages, cover_url: coverUrl };
        """
      timeout = 10
    } as $images
  
    // Fetch linked characters for this story
    db.query instant_story_characters {
      where = $db.instant_story_characters.instant_stories_id == $story.id
      return = {type: "list"}
      output = ["characters_id"]
    } as $character_links
  
    var $story_characters {
      value = []
    }
  
    conditional {
      if (($character_links|count) > 0) {
        db.query characters {
          where = $db.characters.id in $character_links.characters_id
          return = {type: "list"}
          output = ["id", "name", "physical_description", "cover_image.url"]
        } as $story_characters
      }
    }
  
    // Format response matching GET /instant_stories/{id}
    var $story_response {
      value = {}
    }
  
    var $cover_obj {
      value = {url: $images.cover_url}
    }
  
    var.update $story_response {
      value = ``
        |set:"":$story_full
        |set:"pages":$images.pages
        |set:"characters":$story_characters
        |set:"cover_image":$cover_obj
        |unset:"cover_image_s3_key"
    }
  
    // For parent, add approval_state, blocked_reason, approved_at and approval_rejected_at
    conditional {
      if ($is_parent) {
        var $derived_approval_state {
          value = "awaiting"
        }
      
        conditional {
          if ($story_full.parental_approval_required !== true) {
            var.update $derived_approval_state {
              value = "none"
            }
          }
        
          elseif ($story_full.parent_approved === true) {
            var.update $derived_approval_state {
              value = "approved"
            }
          }
        
          elseif ($story_full.approval_rejected_at != null && $story_full.approval_rejected_at !== "") {
            var.update $derived_approval_state {
              value = "rejected"
            }
          }
        }
      
        var.update $story_response {
          value = $story_response
            |set:"approval_state":$derived_approval_state
            |set:"blocked_reason":$story_full.blocked_reason
            |set:"approved_at":$story_full.approved_at
            |set:"approval_rejected_at":$story_full.approval_rejected_at
        }
      }
    }
  }

  response = $story_response
}