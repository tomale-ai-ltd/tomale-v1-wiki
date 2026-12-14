---
type: plan
title: "012 bookshelf and e-reader: Xano AI prompts (R0–R13) and Postman folder 10"
project: tomale-rn-v1
status: draft
date: 2026-12-08
last_verified: 2026-12-08
related:
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[PRD-E-Reader]]"
  - "[[story-creation-flow]]"
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
---

# 012: Xano AI prompts

Paste one at a time, in order. Send Claude the Xano AI's summary (or the code) before publishing each; Claude diffs it against the mirror (operating-model §3.2). Refusals follow 011: `inputerror` (400) with `payload: {code, message}`; not-found is `notfound` (404) with `payload.code`. Strict comparisons everywhere. Checked against the mirror at `6c0ed0f` (sync 04/12) and the gateway contract at `07049a3`.

**Before R1:** two environment variables. `image_gateway_url` (the gateway's base URL, no trailing slash) and `xano_to_gateway_hmac` (the same 64-hex value as the gateway's Secret Manager secret `xano-to-gateway-hmac`). Both point at the **dev** gateway (Kyle 08/12): the current Xano workspace becomes dev, and production is a clone of it later, set to the prod gateway's URL and secret.

**Order and timing:** R0 is a spike that proves the riskiest part (HMAC signing of the exact body, saving raw MP3 bytes, reading the response headers) before anything is built on it. R1–R4 are the narration pipeline and must be published **before image pipeline Session A (about 15–17/12) or after it, not interleaved**: Session A also edits `image_worker_tick`, the reaper and the executors. R5–R8 are the endpoints the app needs (Bookshelf and detail can start on them). R9–R10 tidy up.

## R0: spike (test function, no schema change)
```
Create a custom function test/tts_spike, input text text (default "Once upon a time, a small dragon found a big red ball."). Change nothing else. Request history off (history = 0): it carries a secret.
1. Body: build the JSON string {"text": <text>} once, in a lambda (JSON.stringify), and keep that exact string.
2. Timestamp: Unix epoch seconds as a string (UTC).
3. Signature: in the same lambda, Node crypto: createHmac("sha256", $env.xano_to_gateway_hmac).update(timestamp + "." + body, "utf8").digest("hex").
4. api.request POST $env.image_gateway_url ~ "/v1/tts", timeout 30, headers "Content-Type: application/json", "X-Tomale-Timestamp: <timestamp>", "X-Tomale-Signature: <signature>", and send the exact body string from step 1 as the raw request body (not an object Xano re-serialises: the signature must match byte for byte). Tell me how you sent it raw.
5. On HTTP 200 the body is raw audio/mpeg bytes. storage.create_file_resource (filename "spike.mp3") from the response, then save it as a public audio file (storage.create_attachment or the audio equivalent) and return its URL.
6. Return {status, characters, cost_usd, url}: status from the response, characters and cost from the response headers X-Tomale-Characters and X-Tomale-Cost-Usd. Show me how the headers come back (a list of "Name: value" strings or an object) so later prompts read them the right way.
```
Pass = HTTP 200, a URL that plays the sentence, `characters` 54 or so, `cost_usd` with six decimals. A 401 means the body or timestamp didn't match what was signed. **Passed 09/12** (the spike was never published and has since been deleted; its code is in the 09/12 chat and in the raw note's summary).

## R1: schema
```
Schema change only. Don't change any endpoint or function. Suggest a snapshot first.
1. Table "instant story pages": add audio (audio file field, nullable; use attachment if there's no audio type).
2. Table image_jobs: add "page-audio" to the job_type enum (keep the existing values).
3. Table executor_runs: add "page-audio" to the job_type enum.
4. Table "data models": add "page-audio" to the type enum.
5. Table token_usage: add "story_audio" to the type enum; add int characters (nullable).
6. New table reading_progress: id, users_id (int, references users), user_profiles_id (uuid, references user_profiles), instant_stories_id (int, references "instant stories"), last_page (int, default 0), read_at (timestamp, nullable: the first time this profile reached the last page), times_finished (int, default 0), seconds_read (int, default 0), last_read_at (timestamp, nullable), created_at. Unique index on (user_profiles_id, instant_stories_id); a btree on users_id. No endpoint other than those in R5–R7 reads or writes it. Request history off for it.
7. Table "instant story pages": add phonics_words (json, nullable). (For R11.)
8. Table "data models": also add "phonics-tag" to the type enum; table token_usage: also add "phonics_tag" to the type enum. (For R11.)
9. Table "instant stories": add bool is_favourite (default false). (For R12.)
```
Items 7–9 bring R11 and R12's schema changes forward (09/12) so the schema changes once, under one snapshot.
Then `pnpm run update:datamodel` in Cursor (add `reading_progress` to the generator's domain map).

## R2: the page-audio data model record
```
Add one row to "data models" (no code change): slug "tomale_page_audio_v_1_0", name "Tomale Page Audio V1.0 (Chirp 3 HD Autonoe)", type "page-audio", version "1.0", is_default true, status "active", prompt_template "" , output_schema {}, model_settings {"provider": "google-tts-via-gateway", "voice": "en-GB-Chirp3-HD-Autonoe"}.
The gateway sets speaking rate (0.9), volume (-5 dB) and the MP3 format itself, and Chirp reads the text as written, so the record carries only the voice. Changing the voice later = edit this record (it must be on the gateway's en-GB Chirp 3 HD allowlist, or the gateway refuses with VOICE_NOT_ALLOWED).
```

## R3: the gateway call
```
Create a custom function gateway/tts. Inputs: text text (required), text voice (optional), text filename (required). Request history off (history = 0): it uses a secret. Change nothing else.
1. One api.lambda (timeout 10), exactly this pattern (it passed in the 09/12 spike):
   const crypto = require("crypto");
   const payload = { text: $input.text };
   if ($input.voice) payload.voice = $input.voice;
   const body = JSON.stringify(payload);
   const timestamp = Math.floor(Date.now() / 1000).toString();
   const signature = crypto.createHmac("sha256", $env.xano_to_gateway_hmac).update(timestamp + "." + body, "utf8").digest("hex");
   return { body, timestamp, signature };
2. Inside a try_catch: api.request POST $env.image_gateway_url ~ "/v1/tts", timeout 30, params = the lambda's body string (sent unchanged; never an object), headers "Content-Type: application/json", "X-Tomale-Timestamp: " ~ timestamp, "X-Tomale-Signature: " ~ signature. A thrown error (timeout, no connection) → return {ok: false, retryable: true, status: 0, code: "TTS_UPSTREAM"}.
3. Read response headers as a list of "Name: value" strings (match names lower-cased), with a fallback if they come back as an object.
4. Return by status:
   - 200 → storage.create_file_resource (filename = input filename, filedata = response.result), then save it with the storage call whose result can be written to an `audio` field ("instant story pages".audio is type audio; use the audio-specific storage call if XanoScript has one, else storage.create_attachment, and tell me which), access "public", same filename. Return {ok: true, retryable: false, status: 200, attachment: <the saved attachment>, characters: <x-tomale-characters cast to int>, cost_usd: <x-tomale-cost-usd cast to decimal>}.
   - 429 → {ok: false, retryable: true, status, code: "RATE_LIMITED", retry_after_seconds: <retry-after header cast to int, default 30>}
   - 502 → {ok: false, retryable: true, status, code: "TTS_UPSTREAM"}
   - 503 → {ok: false, retryable: true, status, code: "KILL_SWITCH", retry_after_seconds: 300}
   - 400, 401, 413 or anything else → {ok: false, retryable: false, status, code: <response.result.code if present, else "TTS_FAILED">}
Never return or log the secret, the signature or the request headers, and never build a URL by hand (whoever saves the attachment reads its url from the field).
```
Test in Run & Debug with text "Pip found a big red ball.", filename "r3-test.mp3" → ok true, characters 25, a cost; then the attachment appears in Public files and plays. Then with voice "not-a-voice" → ok false, retryable false, code "VOICE_NOT_ALLOWED". **Published 09/12** (uses storage.create_audio; bracket every filter call inside a condition).

## R4: page-audio jobs (executor, worker, orchestrator)
```
Three changes. Change nothing else; in particular leave ai pipeline/story_completion_check, images_remaining and every image branch exactly as they are (narration never holds up a story).

A. New function "ai pipeline/executor_page_audio". Inputs as executor_page_image: int image_jobs_id, int executor_runs_id. history = 100 (no secret here; the secret lives in gateway/tts).
1. Load the job and the executor run; precondition as executor_page_image (run exists and matches the job). Set executor_runs.started_at; extend the job's lease as executor_page_image does.
2. Load the page (instant_story_pages_id) and its story. If the page or story is missing, the story is deleted, or the page text is empty: mark the job complete, the run success with executor_result {skipped: <reason>}, and stop.
3. Load the default active "data models" record of type "page-audio"; none → terminal (step 6).
4. function.run gateway/tts with the page text, model_settings.voice and filename <story id>_<page id>_<job id>_page.mp3 (gateway/tts saves the public attachment).
5. ok → db.edit the page: audio = the returned attachment, last_modified_at = now. Never build a URL by hand: reads output "audio.url" and Xano generates it, as it does for "image.url". Add a token_usage row: users_id from the story, entity "instant_story_page", entity_id the page id, image_jobs_id, type "story_audio", characters, estimated_cost_usd = cost_usd, provider and model from the record ("google-tts-via-gateway", the voice), result "success", attempt_number = job.attempt, completed_at now. Job complete, run success.
6. Not ok and retryable → job error_retry, retry_at = now + (retry_after_seconds, else $env.image_retry_base_backoff_seconds as an integer), priority + 10, as executor_page_image's retry branch; for code "KILL_SWITCH" also set attempt back by one so a switched-off gateway doesn't use up attempts. Not ok and not retryable → job error_terminal and a token_usage row with result "error". Both: run error with executor_result {status, code} only (small fields, never the audio or text).
7. The error and terminal handling sits outside the success branch, so a failed job never stays processing.

B. "ai pipeline/image_worker_tick": add a branch for job_type "page-audio" exactly like the page-image branch (executor_runs row with executor_name "executor_page_audio" and job_type "page-audio", async-shared dispatch of executor_page_audio, the same dispatch-failure catch). The kill switch, throttle and reaper stay as they are (so image_workers_enabled also pauses narration).

C. "ai pipeline/orchestrator_story_images": after the page-image loop, for each page that has no page-audio job yet, add an image_jobs row: job_type "page-audio", status "queued", instant_stories_id, instant_story_pages_id, priority 60 (ahead of page pictures: each narration takes seconds), attempt 0, max_attempts 5, locked_until now, retry_at now. Count them in jobs_created. Query existing jobs with job_type in ["page-image", "cover-image", "page-audio"].
```
`db.add`/`db.edit` without `enforce_hidden_fields = false` in all new code ([[backend-xano]]); the existing lines in the copied branches can stay until the pre-launch sweep.

## R5: story detail (explicit output, audio, reading)
```
Change GET /instant_stories/{id}. Wrap every filter call inside a condition in its own brackets. Keep the safeguarding branch, the visibility precondition, characters, phonics and the parent approval fields exactly as they are.
1. Replace |set:"":$story (the whole record) with an explicit list of story fields: id, user_profiles_id, title, subtitle, synopsis, user_prompt, theme_id, artwork_style_id, status, status_moderation, total_pages, images_remaining, cover_image (as {url}, like the list's "cover_image.url"), parental_approval_required, parent_approved, phonics_phase_stage_id, is_favourite, generation_started_at, completed_at, created_at, last_modified_at; then theme, artwork_style, pages, characters, blocked_kind and phonics as today. blocked_reason, approved_by_profile_id, approved_at, approval_rejected_at and approval_state stay in the parent block only (as today). Nothing else from the record (no data_models_id, story_pdf, is_public, Views, is_deleted, deleted_at, users_id).
2. Pages: add "audio.url" and "phonics_words" to the output list (both null until set).
3. reading: the reading_progress row for this story and $auth.extras.active_profile.id → {last_page, read: read_at != null, last_read_at}; null when there's none.
```
Field list checked 08/12 against what the app reads from the detail today (011 chat and making screens, 1106 cover, 010 approval review). Then `pnpm run update:openapi`; the app records the new shape in `api/openapi/overrides.yaml` with a fixture.

## R6: Bookshelf list (reading per story)
```
Change GET /instant_stories (list). Keep every filter, the visibility rule, approval_state, the child's redacted awaiting cards and the in_progress and Draft branches exactly as they are.
1. Load the active profile's reading_progress rows for the story ids in the response in one db.query (guard the empty list with a count check).
2. Add reading {last_page, read, last_read_at} (null when none) to each full item. Redacted awaiting cards get nothing extra.
3. Add "is_favourite" to the output list of the default branch (the Bookshelf), as for characters.
Wrap every filter call inside a condition in its own brackets.
```

## R7: reading progress
```
New POST /instant_stories/{id}/reading. Authentication required (users). Inputs: int page (required, min 0: the page the reader is on), int seconds (required, min 0: reading time since the last report). No input is named after a column this endpoint writes. Request history off (history = 0): it records children's activity. Wrap every filter call inside a condition in its own brackets.
1. $auth.extras.active_profile.id must be present, else fail closed as other story endpoints do.
2. Load the story with the same visibility rule as GET /instant_stories/{id} (a child: their own, passed or parent-approved; a parent: any on the account; never deleted; never a safeguarding story). Not visible → notfound payload {code "STORY_NOT_FOUND", message "Story not found."}. status !== "Done" → inputerror payload {code "STORY_NOT_READY", message "This story isn't ready yet."}.
3. Clamp: page to 0..total_pages; seconds to 0..600 (one report never adds more than 10 minutes).
4. Find the reading_progress row for (users_id $auth.id, user_profiles_id the active profile, instant_stories_id). None → db.add with those three, last_page 0, seconds_read 0, times_finished 0, read_at null, last_read_at null.
5. finished = page === total_pages && row.last_page < total_pages. db.edit: last_page = page, seconds_read = row.seconds_read + seconds, last_read_at = now; if finished: times_finished = row.times_finished + 1, and read_at = now when read_at is null.
6. Return {reading: {last_page, read: read_at != null, last_read_at}}.
No log events, no alerts.
```

## R8: delete rules
```
Change DELETE /instant_stories/{id}. Change nothing else.
1. Not found or another account's → notfound payload {code "STORY_NOT_FOUND", message "Story not found."} (today the payload is a plain string).
2. If the active profile is a child (is_child !== false): allowed only when the story is their own (user_profiles_id) and status === "Draft" (011's Story builder). Otherwise inputerror payload {code "PARENT_PROFILE_REQUIRED", message "Parent profile required."}.
3. A story with blocked_kind "safeguarding" can't be deleted through the API by anyone (it is kept for review): STORY_NOT_FOUND, matching what every profile but its creator already sees. (Its creator is a child or adult on a Blocked story, so step 2 would refuse a child anyway.)
4. Soft delete as today (is_deleted, deleted_at). Leave reading_progress rows: the M7 purge removes them with the story.
```

## R9: backfill
```
New custom function admin/backfill_page_audio. Inputs: int limit (default 20), bool dry_run? .
For Done, not deleted, not safeguarding stories, newest first: for each page with audio null, non-empty text and no page-audio job in queued, processing or error_retry, add a page-audio job as in R4 C (priority 40, below new stories). Stop after limit stories. Return {stories, jobs_created} (dry_run counts without adding). Run by hand from Run & Debug; never from the app.
```

## R10: clean-up
```
1. Delete function "ai pipeline/create_tts_audio" (unused prototype; it uploads to Google Drive with the long-lived google_serviceAccountKey). Show me any reference to it first; there should be none.
2. test/tts_spike: already gone (it was never published; deleted 09/12).
```

## R11: sound words for "Show the sounds" (phonics stories only)

> **14/12: R11b was rewritten 13/12 (candidates in code, the model rules out false matches) and R14b changes its output; R11a's data model row and R11c's trigger and backfill stay.**

Scoped with Kyle 09/12: a separate tagging call after the text is written (the story-text record and its prompt stay exactly as they are); only stories made with a phonics focus; only the story's own stage's graphemes; the sound each grapheme makes is the one Tomale Phonics gives it (its `ipa` and `example_words`), with no separate accent rules; existing phonics stories get backfilled. Tricky words need no AI: the app matches the stage's `tricky_words` (already on `GET /instant_stories/{id}`) exactly. Checked against the live story-text record (id 20, `gpt-6-luna`, strict JSON schema) exported 09/12.

### R11a: schema and the data model record
```
Schema change and one new data_models row. Don't change any endpoint or function.
1–3. Schema done in R1 (items 7–8): phonics_words on pages (null = not tagged; [] = tagged, none found), the "phonics-tag" and "phonics_tag" enum values.
4. Add a data_models row: slug "tomale_phonics_tag_v_1_0", name "Tomale Phonics Tag V1.0", type "phonics-tag", version "1.0", is_default true, status "active".
   model_settings: copy the story-text record's (id 20) url, model "gpt-6-luna", provider, pricing, reasoning_effort "none", max_completion_tokens 2000, and set temperature 0.
   output_schema:
   {"type":"object","title":"Tomale Phonics Tag v1.0","additionalProperties":false,"required":["pages"],
    "properties":{"pages":{"type":"array","items":{"type":"object","additionalProperties":false,"required":["id","words"],
      "properties":{"id":{"type":"integer","description":"The page id given"},
        "words":{"type":"array","items":{"type":"object","additionalProperties":false,"required":["word","grapheme"],
          "properties":{"word":{"type":"string","description":"The word exactly as written in the page text"},
            "grapheme":{"type":"string","description":"One grapheme from the list given"}}}}}}}}}
   prompt_template:
   "You help children practise phonics while they read. You will receive a list of graphemes, each with the sound it makes in this phonics scheme (IPA) and example words, and the pages of a short story.
   For each page, list the words in which one of the given graphemes spells that grapheme's sound, as in its example words.
   Rules:
   - Use only the graphemes given. Never add others.
   - Leave a word out when the letters appear but spell a different sound (for example, 'said' does not practise 'ai' as in 'rain').
   - Copy each word exactly as it appears in the page text, without punctuation.
   - List a word once per page, even if it appears more than once.
   - If a page has no such words, return an empty list for it.
   - Return every page id you were given, and only those.
   Return JSON only."
```

### R11b: the tagging function
```
New custom function phonics/tag_story_words. Input: int instant_stories_id. history = 0 (it carries children's story text). Change nothing else.
1. Load the story. If it's missing, deleted, has blocked_kind "safeguarding", or phonics_phase_stage_id is null: return {tagged: false} and stop.
2. Load its pages (id, text), ordered by page_number. Load the stage's graphemes with function.run phonics/phonics_graphemes_by_stage (stage_id = phonics_phase_stage_id): keep grapheme, ipa, example_words. If there are no graphemes, set phonics_words = [] on every page and return {tagged: true}.
3. Load the default active "data models" record of type "phonics-tag".
4. Call the model exactly as generate_story_page_text calls story-text (same api.request shape: model, reasoning_effort when set, temperature, system = prompt_template, response_format json_schema with name = slug, schema = output_schema, strict true; timeout 60). User message: JSON {graphemes: [{grapheme, ipa, example_words}], pages: [{id, text}]}.
5. One retry on a non-2xx response or a decode failure. Record token_usage for each attempt (users_id from the story, entity "instant_story", entity_id the story id, type "phonics_tag", tokens from usage, provider, model, result, attempt_number).
6. Validate before saving, per page: drop any page id that isn't this story's; drop an item whose grapheme isn't one of the stage's graphemes (case-insensitive), whose word doesn't appear in that page's text as a whole word (case-insensitive), or whose grapheme isn't inside the word; drop duplicates. Save phonics_words on each returned page (pages the model left out get []).
7. On failure after the retry: leave phonics_words as it is (null) and return {tagged: false}. Never change the story's status, and never throw: a failed tag must not affect generation (the reader then shows tricky words only).
8. Return {tagged: true, pages: <count>, words: <total kept>}.
```

### R11c: run it after the text, and backfill
```
Two changes. Change nothing else.
A. ai pipeline/generate_story_page_text: after the page texts are saved and the story is set to In Queue, and only when the story's phonics_phase_stage_id is set, run phonics/tag_story_words with runtime_mode "async-shared" inside a try_catch, before (and independent of) the orchestrator call. Stories without a phonics focus are untouched.
B. New custom function admin/backfill_phonics_words. Inputs: int limit (default 20), bool dry_run?. For stories not deleted, not safeguarding, status "Done", with phonics_phase_stage_id set and at least one page where phonics_words is null: run phonics/tag_story_words for each (one at a time), newest first, up to limit. Return {stories, tagged}. dry_run only counts. Run by hand from Run & Debug.
C. GET /instant_stories/{id}: add "phonics_words" to the pages output list (with R5).
```
Postman: 9F gains a check that a new phonics story's pages have `phonics_words` (an array) within a few minutes, every word present in its page text and every grapheme in the stage's list; a non-phonics story's pages keep `phonics_words` null. 10A-1 checks `phonics_words` is in the page output.

## R12: favourite stories (same mechanism as characters)
```
Two changes. Change nothing else. Mirror PATCH /characters/{characters_id}/flags.
1. Schema done in R1 (item 9): is_favourite on "instant stories".
2. New PATCH /instant_stories/{instant_stories_id}/flags. Authentication required (users). Input: bool? favourite? (nullable, checked with !== null; named favourite, not is_favourite, so no input shares a name with a column it writes). Wrap every filter call inside a condition in its own brackets.
   - favourite === null → inputerror payload {code "NOTHING_TO_UPDATE", message "At least one flag must be provided."}.
   - Load the story with the same visibility rule as GET /instant_stories/{id} (a child only their own passed or approved stories; a parent any on the account; never a safeguarding story; never deleted). Not visible → notfound payload {code "STORY_NOT_FOUND", message "Story not found."}. status !== "Done" → inputerror payload {code "STORY_NOT_READY", message "This story isn't ready yet."}.
   - Any profile may change it (no parent check, as for characters). db.edit only is_favourite = favourite and last_modified_at (no enforce_hidden_fields line).
   - Return {id, is_favourite}.
3. Output: done in R5 (detail) and R6 (list).
```
Postman 10E: favourite a Done story → `is_favourite` true on the list and detail; unfavourite → false; empty body → `NOTHING_TO_UPDATE`; a Draft → `STORY_NOT_READY`; the child on a parent-made story → `STORY_NOT_FOUND`.

## R13: the account's country for written content and the narration voice (Kyle 09/12)
```
Four changes. Change nothing else. Wrap every filter call inside a condition in its own brackets.

A. POST /auth/signup: add optional input text? country? filters=trim|upper (an ISO 3166-1 alpha-2 code from the phone's region, e.g. "GB"). When set, look up "locale data" where "ISO3166-1-Alpha-2" == country; found → write its id to users.locale_data_id; not found or not sent → write the "locale data" row whose "ISO3166-1-Alpha-2" is "GB" (id 233 today; look it up, don't hard-code it). Never refuse a signup over the country. Replace the current locale_data_id "0" default with this.

B. New custom function locale/content_country. Input: int users_id. Load the user's locale data row; return {code: its "ISO3166-1-Alpha-2", name: its Name, english: the English variety}. english is from this fixed map: GB "British English", IE "Irish English", US "American English", CA "Canadian English", AU "Australian English", NZ "New Zealand English", ZA "South African English"; any other country → "British English". Missing, 0 or not found → {code: "GB", name: "United Kingdom", english: "British English"}. history = 100.

C. In ai pipeline/generate_story_page_text, POST /instant_stories/{id}/ideas and POST /instant_stories/{id}/surprise (not /idea: its suggest call returns only ids, no text): run locale/content_country for the story's users_id, and append to the system message after the record's prompt_template: "\n\nWrite in <english> spelling and everyday words for a child in <name> (for British English, e.g. colour, neighbour, mum)." Nothing else in those calls changes.

D. ai pipeline/executor_page_audio: run locale/content_country for the story's users_id. Voice = model_settings.voices[<code>] when the record has a voices object with that key, else model_settings.voice. Then edit the default "page-audio" data_models record (tomale_page_audio_v_1_0): model_settings gains "voices": {"GB": "en-GB-Chirp3-HD-Autonoe"}; keep "voice" as the fallback.
```
Postman: signup with `country: "US"` → `GET /auth/me` shows the US locale id; no country → the GB id; `"ZZ"` → the GB id. A new story's text uses British spelling on a GB account. The gateway only accepts en-GB voices until the international release, so add no other countries to `voices` yet.

## R14: tap a highlighted word to hear it (Kyle 13–14/12)

Final V1 scope (Kyle 14/12): on phonics stories, tapping a highlighted word (a stage sound word or a tricky word) plays that word, in the story voice, a little slower. Sounding words out sound by sound is moved to V2 (see "Later"), because a TTS voice can't say pure sounds (tested 14/12) and the fixes (recordings, a cloned voice) cost more than they add for launch.

Decisions: tagging stays AI-assisted, as rewritten and tested on story 749 on 13/12 (code finds every candidate word, the model only rules out false matches, code validates; Kyle 14/12: reliable enough). Tricky words are this stage's only. Word audio is made per story at the narration settings (about $0.005 a story) and the app plays taps at about 0.85× with pitch kept (`setPlaybackRate`); a per-request speaking rate in the gateway only if that sounds stretched in the phone pass. Highlight while playing: the whole word.

Timing (Kyle 14/12): none of R14 starts until the 004 image gateway work has shipped; R14b–R14c come after Session A, which rewrites `image_worker_tick` and the executors (the same don't-interleave rule as R3 and R4). Confirm first that the 13/12 rewrite of `phonics/tag_story_words` (candidates in code) is the published version.

### R14a: grapheme data fixes (by hand)
Row 74 "wr": ipa `r` (not n). Delete the duplicate "ey" (row 77; keep 68). Row 85 "qua": ipa `kwɒ`, examples "squash, quality, squad". Row 34 "th" is already `θ, ð` (13/12). Optional: a short "oo" row (`ʊ`, "book, look, good") with no stage link.

### R14b: tagging output with positions, tricky words and split digraphs
```
Change the custom function phonics/tag_story_words. Keep the candidate step, the model call, the retry, token_usage and the "never throw, never change the story" rule. history = 0.
1. Candidates: a grapheme containing "_" (a_e, e_e, i_e, o_e, u_e) matches its first letter, then exactly one consonant, then its last letter, inside one word (cake, these, like, home, cube); record both letter positions. All other graphemes match as now.
2. Load the stage's own exceptions with function.run phonics/phonics_exceptions_by_stage. A page word that equals an exception (case-insensitive) is tricky and is never a sound candidate.
3. Output per page, in text order (positions are character offsets in the page text, end exclusive):
   {start, end, text, type: "tricky"}
   {start, end, text, type: "sound", graphemes: [{grapheme, at: [start, end] or for a split digraph [[s1, e1], [s2, e2]]}]}
   A sound word lists only the stage graphemes the model kept for it. Words appear once per occurrence (a word used twice on a page appears twice, with its own positions).
4. After saving, when the story is Done or In Queue, add one "word-audio" job per distinct tappable word (lower case) that has no instant_story_word_audio row yet (R14c).
Wrap every filter call in brackets. Return {tagged, pages, words} as now.
```

### R14c: word audio
```
1. Schema: new table instant_story_word_audio: instant_stories_id (int), word (text, lower case), audio (audio, nullable), created_at; unique index on (instant_stories_id, word). image_jobs.job_type: add "word-audio". token_usage.type: add "word_audio".
2. New executor for job_type "word-audio", modelled exactly on the page-audio executor (R4): payload {instant_stories_id, word}. Call gateway/tts with the word as text and the account country's voice (as page audio); save with storage.create_audio into instant_story_word_audio; token_usage type "word_audio", entity "instant_story", entity_id the story. Same retry, failure and kill-switch handling. A failed word never affects the story.
3. image_worker_tick: claim "word-audio" jobs after "page-audio" ones, at most 15 per run (about 30 per phonics story; the gateway allows 5 requests a second with a burst of 20, shared with page audio).
```

### R14d: story detail
```
GET /instant_stories/{id} (R5's output list). Change nothing else.
1. pages[].phonics_words stays in the output (the R14b shape).
2. Add word_audio: an object of {lower-case word: audio url} from instant_story_word_audio for this story (rows with audio only); {} on stories without a phonics focus.
```
The app makes a highlighted word tappable only when it's in `word_audio`; otherwise it is highlighted but not tappable.

### R14e: backfill
`admin/backfill_phonics_words` (R11c) re-tags with R14b and queues word audio. Run it once, dry run first, on dev after R14b–R14d.

### R14 checks (added to the 012 test run, step 2)
- Story 749 re-tagged: "watching" is a sound word with graphemes ch and ng and their positions; "They" is tricky (a 3.2 exception); "the" is a sound word (th); "said" is not tagged; positions cut the page text back to each word exactly.
- A split-digraph stage story: "cake" lists a_e with two positions.
- `GET /instant_stories/749`: `word_audio` fills within a few worker runs; 748 and 750 (no phonics) have `{}` and no word-audio jobs.
- token_usage: word_audio rows with characters and a cost.

## F1: three ideas from "Give me ideas" (011 fix found 09/12)

Cause: the live `story-ideas` record (id 25) never asks for three. Its prompt doesn't mention a count and its output schema has no item limits, so `gpt-6-luna` returns two or three, and `POST /instant_stories/{id}/ideas` passes on whatever comes back. Fix the record's prompt (data, no code), and cap the list in the endpoint in case the model returns more. No `minItems`/`maxItems` in the schema: strict mode may reject them and turn every call into a 503.
```
Two changes. Change nothing else.
1. "data models" row id 25 (tomale_story_ideas_v_1_1): append to prompt_template: " Return exactly 3 ideas, each about something different." Leave output_schema and model_settings as they are.
2. POST /instant_stories/{id}/ideas: after $raw_ideas is set from the model, keep at most the first 3 ($raw_ideas|slice:0:3). The 503 when none come back stays as it is.
```
Postman: 2A-4 returns 3 ideas, five runs in a row.

## 012 backend test run (one pass, after R0–R14 and F1)

Before: `git pull` the mirror; Postman environment on the confirmed `test_mode` parent account with a child profile; story 748 (Done, narrated) as the reader fixture. Record ids as you go.

1. **Generation and narration (folder 2):** 2A-1, 2A-2, 2A-3, 2A-4 (twice: 3 ideas each), 2A-5 (idea, characters, theme), 2B-1. After about 5 minutes: 12 `page-audio` jobs `complete`, `audio` on every page and playable, 12 `story_audio` rows in `token_usage` with `characters` and a cost, the story Done as before, and British spelling in the text.
2. **Sound tagging (R11):** make a phonics story (folder 9 with `phonicsStageId` 10, or 2A-3 after setting a stage). Within a minute of In Queue: `phonics_words` on every page (an array), a `phonics_tag` row with result success (this also proves `gpt-6-luna` accepts temperature 0), every word present in its page and every grapheme in the stage's list. Read three pages by eye: no "said"-type mistakes.
3. **Story detail (R5):** `GET /instant_stories/748` as the parent: 12 pages with `audio.url` and `phonics_words`, `is_favourite`, `reading`, the approval fields, and none of `users_id`, `data_models_id`, `story_pdf`. As the child on its own Done story: no `approval_state`, `blocked_reason` or approval fields. As the child on a parent-made story: 404 `STORY_NOT_FOUND`.
4. **Bookshelf list (R6):** `GET /instant_stories` as the parent: `reading` and `is_favourite` on each story. As the child: waiting cards unchanged. `?in_progress=true` and `?status=Draft` unchanged (folder 9: 9A-3, 9B-2, 9D-3).
5. **Reading progress (R7):** on 748: `{page 3, seconds 40}` → `read` false; `{page 12, seconds 90}` → `read` true; `{page 99, seconds 99999}` → `last_page` 12 and at most 600 seconds added; a Draft → `STORY_NOT_READY`; the child's progress on its own story separate from the parent's.
6. **Favourites (R12):** `{favourite: true}` then `false` on 748, checked on the list and detail; `{}` → `NOTHING_TO_UPDATE`; a Draft → `STORY_NOT_READY`.
7. **Delete (R8):** child on a Done story → `PARENT_PROFILE_REQUIRED`; child on its own draft → 200; parent on a throwaway Done story → 200 and gone from the list; unknown id → 404 `STORY_NOT_FOUND`.
8. **Country (R13):** sign up throwaway accounts with `country: "US"`, without `country`, and with `"ZZ"`; `GET /auth/me` shows the US locale id, then 233, then 233. Run `locale/content_country` on the US account: "American English".
9. **Backfills (R9, R11c):** `admin/backfill_phonics_words` and `admin/backfill_page_audio` with `dry_run: true`, then for real; narration appears on older stories within a few worker runs.
10. **Regression:** the full run in [[test-suite]] (folders 1, 3A-NEG, 3–7 and 9) after `test/reset_fixtures`. Folder 7 (approvals) and 9 read the changed story endpoints.

After: `pnpm run update:openapi` in Cursor; Kyle's notes on any failure go to Claude before fixing.

## Postman folder 10 (Bookshelf and reader)

Gate with env `runReaderTests`. Uses the confirmed `test_mode` account with a Done story (fixture `readerStoryId`; let `test/reset_fixtures` clear its `reading_progress` rows) and a child profile.

- **10A Detail:** 10A-1 parent `GET /instant_stories/{id}` → 12 pages in order, each with `audio` (a URL once narrated), and none of `data_models_id`, `story_pdf`, `users_id`; 10A-2 the same as the child → no `blocked_reason`, `approved_by_profile_id`, `approved_at`, `approval_rejected_at`; 10A-3 another account's story → 404 `STORY_NOT_FOUND`.
- **10B Reading:** 10B-1 `…/reading {page 3, seconds 40}` → `read` false, `last_page` 3; 10B-2 `{page 12, seconds 90}` → `read` true; 10B-3 `{page 99, seconds 99999}` → `last_page` 12, seconds clamped (check `seconds_read` grew by at most 600 in the database); 10B-4 the child's progress on the same story is separate (child `GET` shows `reading` null until it reports); 10B-5 a Draft or In Queue story → `STORY_NOT_READY`; 10B-6 a list call shows `reading` on that story.
- **10C Delete:** 10C-1 child deletes a Done story → `PARENT_PROFILE_REQUIRED`; 10C-2 child deletes own Draft → 200; 10C-3 parent deletes a Done story → 200 and it leaves the list; 10C-4 missing id → 404 `STORY_NOT_FOUND`.
- **10D Narration (by hand, with `runMakeTests`):** make a story, then within a few minutes every page has `audio`, `token_usage` has 12 `story_audio` rows with `characters` and a cost, and the story still reached Done on its pictures alone; with `image_workers_enabled` off, no page-audio job uses up an attempt.
- **Existing folders:** folder 9 and 7 read `GET /instant_stories/{id}`; re-run them after R5 (the explicit output list could drop a field a test asserts).

## Later (not 012)

- **Sounding out words (V2, parked by Kyle 14/12):** tap a word to hear each sound in turn while its letters light up, then the word. Findings so far (see the raw note of 14/12): Google TTS reads a lone sound as its letter name, even with `<phoneme>` (which works on whole words); Gemini TTS reads its text literally; Chirp 3 instant custom voice is closed to new users (Gemini 3.8 voice replication instead, Gemini API only, one-year voices). Options when picked up: record ~50 sounds (candidate: a South Eastern English speaker) with or without a cloned voice for words and stories, or cut sounds out of words spoken by the story voice. Sound breakdowns should come from a dictionary word list (Britfone MIT + CMU BSD, matched in code to the grapheme rows, keyed by Wells lexical sets so accents can be added as data), not AI; a prototype matched 122 of 749's 144 words once about 48 alternative spellings were added.

- Stored audio moves to signed links with the images (MI cut-over for new files, M9 for older ones).
- Regenerating a story's narration after a voice change: R9 with a "replace" flag, if ever needed.
- If reading stats are ever shown to parents, that's a product decision and a privacy-notice change first.

