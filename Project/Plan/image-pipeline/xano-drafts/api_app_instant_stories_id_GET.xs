// Get instant stories record
query "instant_stories/{id}" verb=GET {
  api_group = "app"
  auth = "users"

  input {
    // Story ID
    int id? filters=min:1
  }

  stack {
    // Fetch story record with theme and artwork style addons
    db.get "instant stories" {
      field_name = "id"
      field_value = $input.id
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
    } as $story
  
    // Strict parent check so null/missing fails closed as child
    var $is_parent {
      value = $auth.extras.active_profile.is_child === false
    }
  
    // Safeguarding isolation: visible only to creator profile with minimal fields; everyone else gets 404 STORY_NOT_FOUND
    conditional {
      if ($story != null && $story.blocked_kind === "safeguarding") {
        conditional {
          if ($story.users_id == $auth.id && $story.is_deleted != true && $auth.extras.active_profile.id != null && $story.user_profiles_id == $auth.extras.active_profile.id) {
            return {
              value = {
                id          : $story.id
                status      : $story.status
                blocked_kind: $story.blocked_kind
              }
            }
          }
        
          else {
            precondition (false) {
              error_type = "notfound"
              error = "Story not found."
              payload = {code: "STORY_NOT_FOUND", message: "Story not found."}
            }
          }
        }
      }
    }
  
    // Precondition checking ownership, deletion, and visibility rules
    precondition ($story != null && $story.users_id == $auth.id && $story.is_deleted != true && ($is_parent || ($auth.extras.active_profile.id != null && $story.user_profiles_id == $auth.extras.active_profile.id && ($story.status == "Draft" || $story.status_moderation == "Pass" || ($story.status_moderation == "Parental Approval" && $story.parent_approved))))) {
      error_type = "notfound"
      error = "Story not found."
      payload = {code: "STORY_NOT_FOUND", message: "Story not found."}
    }
  
    // Fetch story pages with audio url and phonics words
    db.query "instant story pages" {
      where = $db.instant_story_pages.instant_stories_id == $story.id
      sort = {instant_story_pages.page_number: "asc"}
      return = {type: "list"}
      output = [
        "id"
        "page_number"
        "text"
        "image.url"
        "image_s3_key"
        "audio.url"
        "phonics_words"
      ]
    } as $story_pages
  
    // SIGNED IMAGES: S3 keys (cover + pages) become CloudFront signed URLs; older stories keep their Xano URLs
    api.lambda {
      code = """
          const keys = [];
          const ck = $var.story.cover_image_s3_key;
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
          const ck = $var.story.cover_image_s3_key;
          const coverNative = $var.story.cover_image && typeof $var.story.cover_image === "object" ? ($var.story.cover_image.url || null) : null;
          const coverUrl = typeof ck === "string" && ck !== "" && signed[ck] ? signed[ck] : coverNative;
          return { pages: pages, cover_url: coverUrl };
        """
      timeout = 10
    } as $images
  
    // Fetch reader progress for the active profile
    var $reading {
      value = null
    }
  
    // Look up reading progress record if active profile is set
    conditional {
      if ($auth.extras.active_profile.id != null) {
        db.query reading_progress {
          where = $db.reading_progress.users_id == $auth.id && $db.reading_progress.user_profiles_id == $auth.extras.active_profile.id && $db.reading_progress.instant_stories_id == $story.id
          return = {type: "single"}
          output = ["last_page", "read_at", "last_read_at"]
        } as $progress_row
      
        conditional {
          if ($progress_row != null) {
            var.update $reading {
              value = {
                last_page   : $progress_row.last_page
                read        : ($progress_row.read_at != null)
                last_read_at: $progress_row.last_read_at
              }
            }
          }
        }
      }
    }
  
    // FORMAT STORY OBJECT
    group {
      stack {
        // Query characters linked to this story
        db.query instant_story_characters {
          where = $db.instant_story_characters.instant_stories_id == $story.id
          return = {type: "list"}
          output = ["characters_id"]
        } as $character_links
      
        // Initialise list of story characters
        var $story_characters {
          value = []
        }
      
        // Fetch character details if any links exist
        conditional {
          if (($character_links|count) > 0) {
            db.query characters {
              where = $db.characters.id in $character_links.characters_id
              return = {type: "list"}
              output = ["id", "name", "physical_description", "cover_image.url"]
            } as $story_characters
          }
        }
      
        // Initialise phonics details
        var $phonics {
          value = null
        }
      
        // Attempt to load phonics stage, scheme, graphemes, and tricky words
        try_catch {
          try {
            conditional {
              if ($story.phonics_phase_stage_id != null && $story.phonics_phase_stage_id != 0) {
                db.get phonics_phase_stage {
                  field_name = "id"
                  field_value = $story.phonics_phase_stage_id
                } as $stage_rec
              
                conditional {
                  if ($stage_rec != null) {
                    var $phase_rec {
                      value = null
                    }
                  
                    conditional {
                      if ($stage_rec.phonics_scheme_phase_id != null && $stage_rec.phonics_scheme_phase_id != 0) {
                        db.get phonics_scheme_phase {
                          field_name = "id"
                          field_value = $stage_rec.phonics_scheme_phase_id
                        } as $phase_rec
                      }
                    }
                  
                    var $scheme_rec {
                      value = null
                    }
                  
                    conditional {
                      if ($phase_rec != null && $phase_rec.phonics_scheme_id != null && $phase_rec.phonics_scheme_id != 0) {
                        db.get phonics_scheme {
                          field_name = "id"
                          field_value = $phase_rec.phonics_scheme_id
                        } as $scheme_rec
                      }
                    }
                  
                    function.run "phonics/phonics_graphemes_by_stage" {
                      input = {stage_id: $stage_rec.id}
                    } as $stage_graphemes_raw
                  
                    var $stage_graphemes_list {
                      value = []
                    }
                  
                    conditional {
                      if (($stage_graphemes_raw|count) > 0) {
                        foreach ($stage_graphemes_raw) {
                          each as $g {
                            var $example_text {
                              value = null
                            }
                          
                            conditional {
                              if ($g.example_words != null && $g.example_words != "") {
                                var.update $example_text {
                                  value = $g.example_words
                                }
                              }
                            }
                          
                            var.update $stage_graphemes_list {
                              value = $stage_graphemes_list
                                |push:```
                                  {
                                    grapheme: $g.grapheme,
                                    example : $example_text
                                  }
                                  ```
                            }
                          }
                        }
                      }
                    }
                  
                    function.run "phonics/phonics_exceptions_by_stage" {
                      input = {stage_id: $stage_rec.id}
                    } as $stage_exceptions_raw
                  
                    var $stage_tricky_words_list {
                      value = []
                    }
                  
                    conditional {
                      if (($stage_exceptions_raw|count) > 0) {
                        foreach ($stage_exceptions_raw) {
                          each as $exc {
                            conditional {
                              if ($exc.word != null && $exc.word != "") {
                                var.update $stage_tricky_words_list {
                                  value = $stage_tricky_words_list|push:$exc.word
                                }
                              }
                            }
                          }
                        }
                      }
                    }
                  
                    var.update $phonics {
                      value = {
                        scheme      : {
                          id  : ($scheme_rec != null ? $scheme_rec.id : null),
                          name: ($scheme_rec != null ? $scheme_rec.name : null)
                        }
                        phase       : {
                          id  : ($phase_rec != null ? $phase_rec.id : null),
                          name: ($phase_rec != null ? $phase_rec.name : null)
                        }
                        stage       : {
                          id  : $stage_rec.id,
                          name: $stage_rec.name
                        }
                        graphemes   : $stage_graphemes_list
                        tricky_words: $stage_tricky_words_list
                      }
                    }
                  }
                }
              }
            }
          }
        
          catch {
            var.update $phonics {
              value = null
            }
          }
        }
      
        // Construct explicit response object with allowed fields only
        var $story_response {
          value = {
            id                        : $story.id
            user_profiles_id          : $story.user_profiles_id
            title                     : $story.title
            subtitle                  : $story.subtitle
            synopsis                  : $story.synopsis
            user_prompt               : $story.user_prompt
            theme_id                  : $story.theme_id
            artwork_style_id          : $story.artwork_style_id
            status                    : $story.status
            status_moderation         : $story.status_moderation
            total_pages               : $story.total_pages
            images_remaining          : $story.images_remaining
            cover_image               : {
              url: $images.cover_url
            }
            parental_approval_required: $story.parental_approval_required
            parent_approved           : $story.parent_approved
            phonics_phase_stage_id    : $story.phonics_phase_stage_id
            is_favourite              : $story.is_favourite
            generation_started_at     : $story.generation_started_at
            completed_at              : $story.completed_at
            created_at                : $story.created_at
            last_modified_at          : $story.last_modified_at
            theme                     : $story.theme
            artwork_style             : $story.artwork_style
            pages                     : $images.pages
            characters                : $story_characters
            blocked_kind              : $story.blocked_kind
            phonics                   : $phonics
            reading                   : $reading
          }
        }
      
        // For parent, add approval_state, blocked_reason, approved_by_profile_id, approved_at and approval_rejected_at
        conditional {
          if ($is_parent) {
            var $derived_approval_state {
              value = "awaiting"
            }
          
            conditional {
              if ($story.parental_approval_required !== true) {
                var.update $derived_approval_state {
                  value = "none"
                }
              }
            
              elseif ($story.parent_approved === true) {
                var.update $derived_approval_state {
                  value = "approved"
                }
              }
            
              elseif ($story.approval_rejected_at != null && $story.approval_rejected_at !== "") {
                var.update $derived_approval_state {
                  value = "rejected"
                }
              }
            }
          
            var.update $story_response {
              value = $story_response
                |set:"approval_state":$derived_approval_state
                |set:"blocked_reason":$story.blocked_reason
                |set:"approved_by_profile_id":$story.approved_by_profile_id
                |set:"approved_at":$story.approved_at
                |set:"approval_rejected_at":$story.approval_rejected_at
            }
          }
        }
      }
    }
  }

  response = $story_response
}