// Query all instant stories records
query instant_stories verb=GET {
  api_group = "app"
  auth = "users"

  input {
    int id?
    text title? filters=trim
    int theme_id?
    int artwork_style_id?
    bool is_public?
    text status? filters=trim
  
    // Optional character filter: only return stories featuring this character
    int? characters_id?
  
    // Optional filter by approval state (parent only)
    enum? approval_state? {
      values = ["awaiting", "rejected"]
    }
  
    // Optional filter: return active profile's in-progress stories (Preparing or In Queue)
    bool in_progress?
  }

  stack {
    // Strict parent check so null/missing fails closed as child
    var $is_parent {
      value = $auth.extras.active_profile.is_child === false
    }
  
    // Look up story IDs linked to character when characters_id is provided
    var $character_story_ids {
      value = []
    }
  
    conditional {
      if ($input.characters_id != null) {
        db.query instant_story_characters {
          where = $db.instant_story_characters.characters_id == $input.characters_id
          return = {type: "list"}
          output = ["instant_stories_id"]
        } as $char_links
      
        conditional {
          if (($char_links|count) > 0) {
            var.update $character_story_ids {
              value = $char_links.instant_stories_id
            }
          }
        }
      }
    }
  
    // Query instant stories based on in_progress flag and status filter
    var $instant_stories {
      value = []
    }
  
    conditional {
      // In-progress: return only active profile's stories with status Preparing or In Queue, newest first
      if ($input.in_progress) {
        db.query "instant stories" {
          where = $db.instant_stories.users_id == $auth.id && ($auth.extras.active_profile.id != null && $db.instant_stories.user_profiles_id == $auth.extras.active_profile.id) && $db.instant_stories.status in ["Preparing", "In Queue"] && ($db.instant_stories.is_deleted == null || $db.instant_stories.is_deleted != true) && ($db.instant_stories.blocked_kind == null || $db.instant_stories.blocked_kind != "safeguarding") && $input.id ==? $db.instant_stories.id && $db.instant_stories.title includes? $input.title && $input.theme_id ==? $db.instant_stories.theme_id && $input.artwork_style_id ==? $db.instant_stories.artwork_style_id && $input.is_public ==? $db.instant_stories.is_public && ($input.characters_id == null || $db.instant_stories.id in $character_story_ids)
          sort = {instant_stories.created_at: "desc"}
          return = {type: "list"}
          output = [
            "id"
            "user_profiles_id"
            "title"
            "subtitle"
            "synopsis"
            "theme_id"
            "status"
            "status_moderation"
            "total_pages"
            "images_remaining"
            "last_modified_at"
            "blocked_kind"
            "Views"
            "parent_approved"
            "parental_approval_required"
            "approval_rejected_at"
            "created_at"
            "cover_image.url"
            "cover_image_s3_key"
          ]
        
          addon = [
            {
              name  : "instant_story_reviews"
              output: ["id", "rating", "comments", "created_at", "users_id"]
              input : {instant_stories_id: $output.$this}
              as    : "instant_story_reviews_id"
            }
            {
              name  : "themes"
              output: ["id", "name"]
              input : {themes_id: $output.theme_id}
              as    : "theme"
            }
          ]
        } as $fetched_in_progress
      
        var.update $instant_stories {
          value = $fetched_in_progress
        }
      }
    
      // Draft: return only active profile's non-empty drafts, newest by last_modified_at first
      elseif ($input.status == "Draft") {
        db.query "instant stories" {
          where = $db.instant_stories.users_id == $auth.id && ($auth.extras.active_profile.id != null && $db.instant_stories.user_profiles_id == $auth.extras.active_profile.id) && $db.instant_stories.status == "Draft" && ($db.instant_stories.is_deleted == null || $db.instant_stories.is_deleted != true) && ($db.instant_stories.user_prompt != null && $db.instant_stories.user_prompt != "") && ($db.instant_stories.blocked_kind == null || $db.instant_stories.blocked_kind != "safeguarding") && $input.id ==? $db.instant_stories.id && $db.instant_stories.title includes? $input.title && $input.theme_id ==? $db.instant_stories.theme_id && $input.artwork_style_id ==? $db.instant_stories.artwork_style_id && $input.is_public ==? $db.instant_stories.is_public && ($input.characters_id == null || $db.instant_stories.id in $character_story_ids)
          sort = {instant_stories.last_modified_at: "desc"}
          return = {type: "list"}
          output = [
            "id"
            "user_profiles_id"
            "title"
            "subtitle"
            "synopsis"
            "theme_id"
            "status"
            "status_moderation"
            "total_pages"
            "images_remaining"
            "last_modified_at"
            "blocked_kind"
            "Views"
            "parent_approved"
            "parental_approval_required"
            "approval_rejected_at"
            "created_at"
            "cover_image.url"
            "cover_image_s3_key"
            "user_prompt"
          ]
        
          addon = [
            {
              name  : "instant_story_reviews"
              output: ["id", "rating", "comments", "created_at", "users_id"]
              input : {instant_stories_id: $output.$this}
              as    : "instant_story_reviews_id"
            }
            {
              name  : "themes"
              output: ["id", "name"]
              input : {themes_id: $output.theme_id}
              as    : "theme"
            }
          ]
        } as $fetched_drafts
      
        var.update $instant_stories {
          value = $fetched_drafts
        }
      }
    
      // Default: existing visibility rules, excluding Drafts when status is null or "", sorted newest first
      else {
        db.query "instant stories" {
          where = $db.instant_stories.users_id == $auth.id && $input.id ==? $db.instant_stories.id && $db.instant_stories.title includes? $input.title && $input.theme_id ==? $db.instant_stories.theme_id && $input.artwork_style_id ==? $db.instant_stories.artwork_style_id && $input.is_public ==? $db.instant_stories.is_public && ((($input.status == null || $input.status == "") && ($db.instant_stories.status == null || $db.instant_stories.status != "Draft")) || ($input.status != null && $input.status != "" && $input.status ==? $db.instant_stories.status)) && ($input.characters_id == null || $db.instant_stories.id in $character_story_ids) && ($db.instant_stories.is_deleted == null || $db.instant_stories.is_deleted != true) && ($db.instant_stories.blocked_kind == null || $db.instant_stories.blocked_kind != "safeguarding") && ($is_parent || ($auth.extras.active_profile.id != null && $db.instant_stories.user_profiles_id == $auth.extras.active_profile.id && ($db.instant_stories.status_moderation == "Pass" || ($db.instant_stories.status_moderation == "Parental Approval" && $db.instant_stories.parent_approved))))
          sort = {instant_stories.created_at: "desc"}
          return = {type: "list"}
          output = [
            "id"
            "user_profiles_id"
            "title"
            "subtitle"
            "synopsis"
            "theme_id"
            "status"
            "status_moderation"
            "total_pages"
            "images_remaining"
            "last_modified_at"
            "blocked_kind"
            "Views"
            "parent_approved"
            "parental_approval_required"
            "approval_rejected_at"
            "is_favourite"
            "created_at"
            "cover_image.url"
            "cover_image_s3_key"
          ]
        
          addon = [
            {
              name  : "instant_story_reviews"
              output: ["id", "rating", "comments", "created_at", "users_id"]
              input : {instant_stories_id: $output.$this}
              as    : "instant_story_reviews_id"
            }
            {
              name  : "themes"
              output: ["id", "name"]
              input : {themes_id: $output.theme_id}
              as    : "theme"
            }
          ]
        } as $fetched_default
      
        var.update $instant_stories {
          value = $fetched_default
        }
      }
    }
  
    // SIGNED COVERS: S3 cover keys become CloudFront signed URLs; older stories keep their Xano URLs
    api.lambda {
      code = """
          const keys = [];
          for (const s of ($var.instant_stories || [])) {
            if (s && typeof s.cover_image_s3_key === "string" && s.cover_image_s3_key !== "") keys.push(s.cover_image_s3_key);
          }
          return keys;
        """
      timeout = 10
    } as $cover_keys
  
    var $signed_covers {
      value = {}
    }
  
    conditional {
      if (($cover_keys|count) > 0) {
        function.run "media/sign_keys" {
          input = {keys: $cover_keys}
        } as $signed_cover_urls
      
        var.update $signed_covers {
          value = $signed_cover_urls
        }
      }
    }
  
    api.lambda {
      code = """
          const signed = $var.signed_covers || {};
          return ($var.instant_stories || []).map((s) => {
            const out = Object.assign({}, s);
            const key = typeof s.cover_image_s3_key === "string" && s.cover_image_s3_key !== "" ? s.cover_image_s3_key : null;
            delete out.cover_image_s3_key;
            if (key && signed[key]) out.cover_image = { url: signed[key] };
            return out;
          });
        """
      timeout = 10
    } as $stories_with_covers
  
    var.update $instant_stories {
      value = $stories_with_covers
    }
  
    // Batch query linked characters for all fetched stories
    var $story_char_links {
      value = []
    }
  
    var $all_characters {
      value = []
    }
  
    conditional {
      if (($instant_stories|count) > 0) {
        db.query instant_story_characters {
          where = $db.instant_story_characters.instant_stories_id in $instant_stories.id
          return = {type: "list"}
          output = ["instant_stories_id", "characters_id"]
        } as $fetched_char_links
      
        conditional {
          if (($fetched_char_links|count) > 0) {
            var.update $story_char_links {
              value = $fetched_char_links
            }
          
            var $unique_char_ids {
              value = $fetched_char_links.characters_id|unique
            }
          
            conditional {
              if (($unique_char_ids|count) > 0) {
                db.query characters {
                  where = $db.characters.id in $unique_char_ids
                  return = {type: "list"}
                  output = ["id", "name", "cover_image"]
                } as $fetched_chars
              
                var.update $all_characters {
                  value = $fetched_chars
                }
              }
            }
          }
        }
      }
    }
  
    // Batch query reading progress for active profile for all fetched stories
    var $story_reading_progress {
      value = []
    }
  
    conditional {
      if ($auth.extras.active_profile.id != null && (($instant_stories|count) > 0)) {
        db.query reading_progress {
          where = $db.reading_progress.users_id == $auth.id && $db.reading_progress.user_profiles_id == $auth.extras.active_profile.id && $db.reading_progress.instant_stories_id in $instant_stories.id
          return = {type: "list"}
          output = ["instant_stories_id", "last_page", "read_at", "last_read_at"]
        } as $fetched_reading_progress
      
        conditional {
          if (($fetched_reading_progress|count) > 0) {
            var.update $story_reading_progress {
              value = $fetched_reading_progress
            }
          }
        }
      }
    }
  
    // Build response array with derived approval_state, theme, and characters
    var $stories_response {
      value = []
    }
  
    conditional {
      if (($instant_stories|count) > 0) {
        foreach ($instant_stories) {
          each as $story_item {
            // Derive approval_state for story
            var $derived_state {
              value = "awaiting"
            }
          
            conditional {
              if ($story_item.parental_approval_required !== true) {
                var.update $derived_state {
                  value = "none"
                }
              }
            
              elseif ($story_item.parent_approved === true) {
                var.update $derived_state {
                  value = "approved"
                }
              }
            
              elseif ($story_item.approval_rejected_at != null && $story_item.approval_rejected_at !== "") {
                var.update $derived_state {
                  value = "rejected"
                }
              }
            }
          
            // Normalise theme to {id, name} or null
            var $theme_obj {
              value = null
            }
          
            conditional {
              if (($story_item|has:"theme") && $story_item.theme != null && ($story_item.theme|has:"id")) {
                var.update $theme_obj {
                  value = {id: $story_item.theme.id, name: $story_item.theme.name}
                }
              }
            }
          
            // Assemble characters [{id, name, cover_image}] for this story
            var $item_char_ids {
              value = ($story_char_links|filter:($$.instant_stories_id == $story_item.id)).characters_id
            }
          
            var $story_characters {
              value = []
            }
          
            conditional {
              if (($item_char_ids|count) > 0) {
                foreach ($item_char_ids) {
                  each as $cid {
                    var $matching_char {
                      value = ($all_characters|filter:($$.id == $cid))|first
                    }
                  
                    conditional {
                      if ($matching_char != null) {
                        array.push $story_characters {
                          value = {
                            id         : $matching_char.id
                            name       : $matching_char.name
                            cover_image: $matching_char.cover_image
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
          
            // Find reading progress for active profile on this story
            var $reading_obj {
              value = null
            }
          
            conditional {
              if (($story_reading_progress|count) > 0) {
                var $story_progress {
                  value = ($story_reading_progress|filter:($$.instant_stories_id == $story_item.id))|first
                }
              
                conditional {
                  if ($story_progress != null) {
                    var.update $reading_obj {
                      value = {
                        last_page   : $story_progress.last_page
                        read        : ($story_progress.read_at != null)
                        last_read_at: $story_progress.last_read_at
                      }
                    }
                  }
                }
              }
            }
          
            var $story_with_state {
              value = $story_item
                |set:"approval_state":$derived_state
                |set:"theme":$theme_obj
                |set:"characters":$story_characters
                |set:"reading":$reading_obj
                |unset:"parental_approval_required"
                |unset:"approval_rejected_at"
            }
          
            var $item_to_push {
              value = $story_with_state
            }
          
            // For in_progress child profile, stories awaiting parental approval return a redacted card
            conditional {
              if ($input.in_progress && !$is_parent && $story_item.status_moderation == "Parental Approval" && $story_item.parent_approved !== true) {
                var.update $item_to_push {
                  value = {
                    id              : $story_item.id
                    title           : $story_item.title
                    status          : $story_item.status
                    total_pages     : $story_item.total_pages
                    images_remaining: $story_item.images_remaining
                    last_modified_at: $story_item.last_modified_at
                    approval_state  : "awaiting"
                    created_at      : $story_item.created_at
                  }
                }
              }
            }
          
            var $include_item {
              value = true
            }
          
            conditional {
              if ($input.approval_state != null && $input.approval_state !== "") {
                var.update $include_item {
                  value = $item_to_push.approval_state === $input.approval_state
                }
              }
            }
          
            conditional {
              if ($include_item) {
                array.push $stories_response {
                  value = $item_to_push
                }
              }
            }
          }
        }
      }
    }
  
    // For a child profile, query their own awaiting stories and append as redacted cards
    conditional {
      if (!$is_parent && $auth.extras.active_profile.id != null && $input.in_progress != true && $input.status != "Draft" && ($input.approval_state == null || $input.approval_state === "" || $input.approval_state === "awaiting")) {
        db.query "instant stories" {
          where = $db.instant_stories.users_id == $auth.id && $db.instant_stories.user_profiles_id == $auth.extras.active_profile.id && ($db.instant_stories.is_deleted == null || $db.instant_stories.is_deleted != true) && ($db.instant_stories.blocked_kind == null || $db.instant_stories.blocked_kind != "safeguarding") && $db.instant_stories.status_moderation == "Parental Approval" && ($db.instant_stories.parent_approved == null || $db.instant_stories.parent_approved != true) && ($db.instant_stories.approval_rejected_at == null || $db.instant_stories.approval_rejected_at == "") && $input.id ==? $db.instant_stories.id && $db.instant_stories.title includes? $input.title && $input.theme_id ==? $db.instant_stories.theme_id && $input.artwork_style_id ==? $db.instant_stories.artwork_style_id && $input.is_public ==? $db.instant_stories.is_public && $input.status ==? $db.instant_stories.status && ($input.characters_id == null || $db.instant_stories.id in $character_story_ids)
          sort = {instant_stories.created_at: "desc"}
          return = {type: "list"}
          output = ["id", "title", "created_at"]
        } as $awaiting_stories
      
        conditional {
          if (($awaiting_stories|count) > 0) {
            foreach ($awaiting_stories) {
              each as $awaiting_story {
                var $redacted_card {
                  value = {
                    id            : $awaiting_story.id
                    title         : $awaiting_story.title
                    approval_state: "awaiting"
                    created_at    : $awaiting_story.created_at
                  }
                }
              
                array.push $stories_response {
                  value = $redacted_card
                }
              }
            }
          }
        }
      }
    }
  }

  response = $stories_response
  history = 100

  test "Account - Kyle@tomale Profile: Kyle (adult, default)" {
    input = {
      id              : ""
      title           : ""
      theme_id        : ""
      artwork_style_id: ""
      is_public       : ""
      status          : ""
    }
  }
}