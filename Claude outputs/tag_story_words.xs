// Tags phonics words in a story's pages against the stage's graphemes using LLM.
function "phonics/tag_story_words" {
  input {
    // Identifier of the instant story to tag
    int instant_stories_id
  }

  stack {
    // 1. Load the story
    db.get "instant stories" {
      field_name = "id"
      field_value = $input.instant_stories_id
    } as $story
  
    // Check if missing, deleted, safeguarding, or missing phonics_phase_stage_id
    conditional {
      if ($story == null || $story.is_deleted || ($story.deleted_at != null && $story.deleted_at != "") || $story.blocked_kind == "safeguarding" || $story.phonics_phase_stage_id == null || $story.phonics_phase_stage_id == 0) {
        return {
          value = {tagged: false}
        }
      }
    }
  
    // Wrap the rest of the function body in a try_catch that returns {tagged: false}
    try_catch {
      try {
        // 2. Load pages ordered by page_number
        db.query "instant story pages" {
          where = $db.instant_story_pages.instant_stories_id == $story.id
          sort = {instant_story_pages.page_number: "asc"}
          return = {type: "list"}
          output = ["id", "text"]
        } as $story_pages
      
        // Load the stage's graphemes
        function.run "phonics/phonics_graphemes_by_stage" {
          input = {stage_id: $story.phonics_phase_stage_id}
        } as $raw_graphemes
      
        var $stage_graphemes {
          value = []
        }
      
        conditional {
          if (($raw_graphemes|count) > 0) {
            foreach ($raw_graphemes) {
              each as $g {
                conditional {
                  if ($g.grapheme != null && $g.grapheme != "") {
                    var.update $stage_graphemes {
                      value = $stage_graphemes
                        |push:({}
                          |set:"grapheme":$g.grapheme
                          |set:"ipa":$g.ipa
                          |set:"example_words":$g.example_words
                        )
                    }
                  }
                }
              }
            }
          }
        }
      
        // If there are no graphemes, set phonics_words = [] on every page and return
        conditional {
          if (($stage_graphemes|count) == 0) {
            foreach ($story_pages) {
              each as $p {
                db.edit "instant story pages" {
                  field_name = "id"
                  field_value = $p.id
                  data = {phonics_words: []}
                } as $cleared_page
              }
            }
          
            return {
              value = {tagged: true, pages: $story_pages|count, words: 0}
            }
          }
        }
      
        // 3. Load default active data models record of type phonics-tag
        db.query "data models" {
          where = $db.data_models.type == "phonics-tag" && $db.data_models.is_default == true && $db.data_models.status == "active"
          return = {type: "single"}
        } as $data_model
      
        conditional {
          if ($data_model == null) {
            return {
              value = {tagged: false}
            }
          }
        }
      
        // 4. Build candidate words per page in code, so no word can be missed; the model only rules out false matches
        api.lambda {
          code = """
              const pages = Array.isArray($var.story_pages) ? $var.story_pages : [];
              const graphemes = (Array.isArray($var.stage_graphemes) ? $var.stage_graphemes : [])
                .map(g => String((g && g.grapheme) || "").trim().toLowerCase())
                .filter(Boolean);
              let total = 0;
              const out = pages.map(p => {
                const text = p.text ? String(p.text) : "";
                const isLetter = ch => ch.toLowerCase() !== ch.toUpperCase();
                const isApos = ch => ch === "'" || ch === "’";
                const words = [];
                let cur = "";
                for (const ch of text) {
                  if (isLetter(ch) || isApos(ch)) {
                    cur += ch;
                  } else {
                    if (cur) words.push(cur);
                    cur = "";
                  }
                }
                if (cur) words.push(cur);
                for (let i = 0; i < words.length; i++) {
                  let w = words[i];
                  while (w.length && isApos(w[0])) w = w.slice(1);
                  while (w.length && isApos(w[w.length - 1])) w = w.slice(0, -1);
                  words[i] = w;
                }
                const seen = new Set();
                const candidates = [];
                for (const w of words.filter(Boolean)) {
                  const lw = w.toLowerCase();
                  for (const g of graphemes) {
                    if (lw.includes(g)) {
                      const k = lw + "::" + g;
                      if (!seen.has(k)) {
                        seen.add(k);
                        candidates.push({ word: w, grapheme: g });
                      }
                    }
                  }
                }
                total += candidates.length;
                return { id: p.id, text: text, candidates: candidates };
              });
              return { pages: out, total: total };
            """
          timeout = 10
        } as $candidate_data
      
        // No candidates anywhere: tag every page as empty without calling the model
        conditional {
          if ($candidate_data.total == 0) {
            foreach ($story_pages) {
              each as $p0 {
                db.edit "instant story pages" {
                  field_name = "id"
                  field_value = $p0.id
                  data = {phonics_words: []}
                } as $empty_page
              }
            }
          
            return {
              value = {tagged: true, pages: $story_pages|count, words: 0}
            }
          }
        }
      
        var $user_payload {
          value = {}
            |set:"graphemes":$stage_graphemes
            |set:"pages":$candidate_data.pages
        }
      
        var $request_params {
          value = {}
            |set:"model":$data_model.model_settings.model
            |set_ifnotempty:"reasoning_effort":($data_model.model_settings|get:"reasoning_effort")
            |set:"temperature":($data_model.model_settings|get:"temperature")
            |set_ifnotempty:"max_completion_tokens":($data_model.model_settings|get:"max_completion_tokens")
            |set:"messages":([]
              |push:({}
                |set:"role":"system"
                |set:"content":$data_model.prompt_template
              )
              |push:({}
                |set:"role":"user"
                |set:"content":($user_payload|json_encode)
              )
            )
            |set:"response_format":({}
              |set:"type":"json_schema"
              |set:"json_schema":({}
                |set:"name":$data_model.slug
                |set:"schema":$data_model.output_schema
                |set:"strict":true
              )
            )
        }
      
        // 5. Retry loop and token usage
        var $retry_params {
          value = {}
            |set:"attempt":0
            |set:"max_attempts":2
            |set:"success":false
        }
      
        var $model_output {
          value = null
        }
      
        while ($retry_params.attempt < $retry_params.max_attempts && $retry_params.success == false) {
          each {
            var.update $retry_params {
              value = $retry_params
                |set:"attempt":$retry_params.attempt + 1
            }
          
            try_catch {
              try {
                api.request {
                  url = $data_model.model_settings.url
                  method = "POST"
                  params = $request_params
                  headers = []
                    |push:("Authorization: Bearer %s"|sprintf:$env.openai_api_key)
                    |push:"Content-Type: application/json"
                  timeout = 60
                } as $openai
              
                conditional {
                  if ($openai.response.status >= 200 && $openai.response.status < 300) {
                    var $decoded_json {
                      value = null
                    }
                  
                    conditional {
                      if ($openai.response.result.choices != null && (($openai.response.result.choices|count) > 0) && $openai.response.result.choices[0].message.content != null && $openai.response.result.choices[0].message.content != "") {
                        var.update $decoded_json {
                          value = $openai.response.result.choices[0].message.content|json_decode
                        }
                      }
                    }
                  
                    conditional {
                      if ($decoded_json != null) {
                        var.update $retry_params {
                          value = $retry_params|set:"success":true
                        }
                      
                        var.update $model_output {
                          value = $decoded_json
                        }
                      
                        db.add token_usage {
                          data = {
                            users_id      : $story.users_id
                            entity        : "instant_story"
                            entity_id     : $story.id
                            type          : "phonics_tag"
                            input_tokens  : $openai.response.result.usage.prompt_tokens
                            output_tokens : $openai.response.result.usage.completion_tokens
                            total_tokens  : $openai.response.result.usage.total_tokens
                            provider      : $data_model.model_settings.provider
                            model         : $data_model.model_settings.model
                            result        : "success"
                            attempt_number: $retry_params.attempt
                            created_at    : now
                          }
                        } as $token_usage
                      
                        break
                      }
                    
                      else {
                        db.add token_usage {
                          data = {
                            users_id      : $story.users_id
                            entity        : "instant_story"
                            entity_id     : $story.id
                            type          : "phonics_tag"
                            input_tokens  : $openai.response.result.usage.prompt_tokens
                            output_tokens : $openai.response.result.usage.completion_tokens
                            total_tokens  : $openai.response.result.usage.total_tokens
                            provider      : $data_model.model_settings.provider
                            model         : $data_model.model_settings.model
                            result        : "error"
                            attempt_number: $retry_params.attempt
                            created_at    : now
                          }
                        } as $token_usage
                      }
                    }
                  }
                
                  else {
                    var $err_in_tokens {
                      value = 0
                    }
                  
                    var $err_out_tokens {
                      value = 0
                    }
                  
                    var $err_tot_tokens {
                      value = 0
                    }
                  
                    conditional {
                      if ($openai.response.result.usage.prompt_tokens != null) {
                        var.update $err_in_tokens {
                          value = $openai.response.result.usage.prompt_tokens
                        }
                      }
                    }
                  
                    conditional {
                      if ($openai.response.result.usage.completion_tokens != null) {
                        var.update $err_out_tokens {
                          value = $openai.response.result.usage.completion_tokens
                        }
                      }
                    }
                  
                    conditional {
                      if ($openai.response.result.usage.total_tokens != null) {
                        var.update $err_tot_tokens {
                          value = $openai.response.result.usage.total_tokens
                        }
                      }
                    }
                  
                    db.add token_usage {
                      data = {
                        users_id      : $story.users_id
                        entity        : "instant_story"
                        entity_id     : $story.id
                        type          : "phonics_tag"
                        input_tokens  : $err_in_tokens
                        output_tokens : $err_out_tokens
                        total_tokens  : $err_tot_tokens
                        provider      : $data_model.model_settings.provider
                        model         : $data_model.model_settings.model
                        result        : "error"
                        attempt_number: $retry_params.attempt
                        created_at    : now
                      }
                    } as $token_usage
                  }
                }
              }
            
              catch {
                db.add token_usage {
                  data = {
                    users_id      : $story.users_id
                    entity        : "instant_story"
                    entity_id     : $story.id
                    type          : "phonics_tag"
                    input_tokens  : 0
                    output_tokens : 0
                    total_tokens  : 0
                    provider      : $data_model.model_settings.provider
                    model         : $data_model.model_settings.model
                    result        : "error"
                    attempt_number: $retry_params.attempt
                    created_at    : now
                  }
                } as $token_usage
              }
            }
          }
        }
      
        // 7. Check if model call succeeded
        conditional {
          if ($retry_params.success == false) {
            return {
              value = {tagged: false}
            }
          }
        }
      
        // 6. Validate with api.lambda
        api.lambda {
          code = """
              const modelOutput = $var.model_output || {};
              let modelPages = [];
              if (Array.isArray(modelOutput)) {
                modelPages = modelOutput;
              } else if (Array.isArray(modelOutput.pages)) {
                modelPages = modelOutput.pages;
              }
            
              const storyPages = Array.isArray($var.story_pages) ? $var.story_pages : [];
              const stageGraphemes = Array.isArray($var.stage_graphemes) ? $var.stage_graphemes : [];
            
              const validGraphemes = new Set();
              for (const g of stageGraphemes) {
                if (g && typeof g === "object" && g.grapheme) {
                  validGraphemes.add(String(g.grapheme).trim().toLowerCase());
                } else if (typeof g === "string") {
                  validGraphemes.add(g.trim().toLowerCase());
                }
              }
            
              const candidatePages = ($var.candidate_data && Array.isArray($var.candidate_data.pages)) ? $var.candidate_data.pages : [];
              const candidateKeys = {};
              for (const cp of candidatePages) {
                const keys = new Set();
                for (const c of (Array.isArray(cp.candidates) ? cp.candidates : [])) {
                  keys.add(String(c.word).toLowerCase() + "::" + String(c.grapheme).toLowerCase());
                }
                candidateKeys[String(cp.id)] = keys;
              }
            
              const result = {};
            
              for (const sp of storyPages) {
                const pageId = sp.id;
                result[pageId] = [];
                const pageText = sp.text ? String(sp.text) : "";
                const lowerText = pageText.toLowerCase();
            
                const mPage = modelPages.find(p => p && String(p.id !== undefined ? p.id : p.page_id) === String(pageId));
                if (!mPage) {
                  continue;
                }
            
                let items = [];
                if (Array.isArray(mPage)) {
                  items = mPage;
                } else if (Array.isArray(mPage.words)) {
                  items = mPage.words;
                } else if (Array.isArray(mPage.phonics_words)) {
                  items = mPage.phonics_words;
                } else if (Array.isArray(mPage.items)) {
                  items = mPage.items;
                } else {
                  for (const k of Object.keys(mPage)) {
                    if (Array.isArray(mPage[k]) && mPage[k].length > 0 && typeof mPage[k][0] === "object" && mPage[k][0] !== null && "word" in mPage[k][0]) {
                      items = mPage[k];
                      break;
                    }
                  }
                }
            
                const seen = new Set();
            
                for (const item of items) {
                  if (!item || typeof item !== "object") continue;
                  const word = item.word ? String(item.word).trim() : "";
                  const grapheme = item.grapheme ? String(item.grapheme).trim() : "";
            
                  if (!word || !grapheme) continue;
            
                  const lowerGrapheme = grapheme.toLowerCase();
                  const lowerWord = word.toLowerCase();
            
                  // 1. grapheme matches one of stage's graphemes (case-insensitive)
                  if (!validGraphemes.has(lowerGrapheme)) {
                    continue;
                  }
            
                  // 2. grapheme is inside the word
                  if (!lowerWord.includes(lowerGrapheme)) {
                    continue;
                  }
            
                  // 3. word appears in that page's text as a whole word (case-insensitive, letters only around it)
                  let wordFound = false;
                  if (lowerWord.length > 0 && lowerText.length > 0) {
                    let idx = 0;
                    while ((idx = lowerText.indexOf(lowerWord, idx)) !== -1) {
                      const beforeChar = idx > 0 ? lowerText[idx - 1] : " ";
                      const afterIdx = idx + lowerWord.length;
                      const afterChar = afterIdx < lowerText.length ? lowerText[afterIdx] : " ";
            
                      const beforeIsLetter = beforeChar.toLowerCase() !== beforeChar.toUpperCase();
                      const afterIsLetter = afterChar.toLowerCase() !== afterChar.toUpperCase();
            
                      if (!beforeIsLetter && !afterIsLetter) {
                        wordFound = true;
                        break;
                      }
                      idx += 1;
                    }
                  }
                  if (!wordFound) {
                    continue;
                  }
            
                  // 3b. must be one of the candidates found in code for this page
                  const pageKeys = candidateKeys[String(pageId)];
                  if (!pageKeys || !pageKeys.has(lowerWord + "::" + lowerGrapheme)) {
                    continue;
                  }
            
                  // 4. drop duplicates
                  const dupKey = lowerWord + "::" + lowerGrapheme;
                  if (seen.has(dupKey)) {
                    continue;
                  }
                  seen.add(dupKey);
            
                  result[pageId].push({
                    word: word,
                    grapheme: grapheme
                  });
                }
              }
            
              return result;
            """
          timeout = 10
        } as $validated
      
        // Save phonics_words on each page
        var $total_words {
          value = 0
        }
      
        foreach ($story_pages) {
          each as $page {
            var $p_key {
              value = $page.id|to_text
            }
          
            var $page_words {
              value = []
            }
          
            conditional {
              if ($validated|has:$p_key) {
                var.update $page_words {
                  value = $validated|get:$p_key
                }
              }
            
              elseif ($validated|has:$page.id) {
                var.update $page_words {
                  value = $validated|get:$page.id
                }
              }
            }
          
            conditional {
              if ($page_words == null) {
                var.update $page_words {
                  value = []
                }
              }
            }
          
            var.update $total_words {
              value = $total_words + ($page_words|count)
            }
          
            db.edit "instant story pages" {
              field_name = "id"
              field_value = $page.id
              data = {phonics_words: $page_words}
            } as $saved_page
          }
        }
      
        // 8. Return success response
        return {
          value = {
            tagged: true
            pages : $story_pages|count
            words : $total_words
          }
        }
      }
    
      catch {
        return {
          value = {tagged: false}
        }
      }
    }
  }

  response = {tagged: false}
  history = 0
}