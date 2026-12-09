---
type: plan
title: "012 bookshelf and e-reader: Xano AI prompts (R0–R11) and Postman folder 10"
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
Pass = HTTP 200, a URL that plays the sentence, `characters` 54 or so, `cost_usd` with six decimals. A 401 means the body or timestamp didn't match what was signed. Delete `test/tts_spike` after R3 is published.

## R1: schema
```
Schema change only. Don't change any endpoint or function. Suggest a snapshot first.
1. Table "instant story pages": add audio (audio file field, nullable; use attachment if there's no audio type).
2. Table image_jobs: add "page-audio" to the job_type enum (keep the existing values).
3. Table executor_runs: add "page-audio" to the job_type enum.
4. Table "data models": add "page-audio" to the type enum.
5. Table token_usage: add "story_audio" to the type enum; add int characters (nullable).
6. New table reading_progress: id, users_id (int, references users), user_profiles_id (uuid, references user_profiles), instant_stories_id (int, references "instant stories"), last_page (int, default 0), read_at (timestamp, nullable: the first time this profile reached the last page), times_finished (int, default 0), seconds_read (int, default 0), last_read_at (timestamp, nullable), created_at. Unique index on (user_profiles_id, instant_stories_id); a btree on users_id. No endpoint other than those in R5–R7 reads or writes it. Request history off for it.
```
Then `pnpm run update:datamodel` in Cursor (add `reading_progress` to the generator's domain map).

## R2: the page-audio data model record
```
Add one row to "data models" (no code change): slug "page-audio-chirp3-autonoe", name "Page narration (Chirp 3 HD Autonoe)", type "page-audio", version "1", is_default true, status "active", prompt_template "" , output_schema {}, model_settings {"provider": "google-tts-via-gateway", "voice": "en-GB-Chirp3-HD-Autonoe"}.
The gateway sets speaking rate (0.9), volume (-5 dB) and the MP3 format itself, and Chirp reads the text as written, so the record carries only the voice. Changing the voice later = edit this record (it must be on the gateway's en-GB Chirp 3 HD allowlist, or the gateway refuses with VOICE_NOT_ALLOWED).
```

## R3: the gateway call
```
Create a custom function gateway/tts. Inputs: text text, text voice (optional). Request history off (history = 0). Change nothing else.
Do exactly what test/tts_spike does (steps 1–5 of R0, using what we learnt there), with {"text", "voice"} in the body when voice is set, but don't save anything. Return:
- 200 → {ok: true, retryable: false, status: 200, file: <the file resource>, characters: <int from X-Tomale-Characters>, cost_usd: <decimal from X-Tomale-Cost-Usd>}
- 429 → {ok: false, retryable: true, status, code: "RATE_LIMITED", retry_after_seconds: <Retry-After header, default 30>}
- 502, a timeout or no response → {ok: false, retryable: true, status, code: "TTS_UPSTREAM"}
- 503 → {ok: false, retryable: true, status, code: "KILL_SWITCH", retry_after_seconds: 300}
- 400, 401, 413 or anything else → {ok: false, retryable: false, status, code: <payload code if present, else "TTS_FAILED">}
Never return or log the secret, the signature or the request headers. Never put the audio bytes in a log.
```

## R4: page-audio jobs (executor, worker, orchestrator)
```
Three changes. Change nothing else; in particular leave ai pipeline/story_completion_check, images_remaining and every image branch exactly as they are (narration never holds up a story).

A. New function "ai pipeline/executor_page_audio". Inputs as executor_page_image: int image_jobs_id, int executor_runs_id. history = 100 (no secret here; the secret lives in gateway/tts).
1. Load the job and the executor run; precondition as executor_page_image (run exists and matches the job). Set executor_runs.started_at; extend the job's lease as executor_page_image does.
2. Load the page (instant_story_pages_id) and its story. If the page or story is missing, the story is deleted, or the page text is empty: mark the job complete, the run success with executor_result {skipped: <reason>}, and stop.
3. Load the default active "data models" record of type "page-audio"; none → terminal (step 6).
4. function.run gateway/tts with the page text and model_settings.voice.
5. ok → save the file as a public audio file named <story id>_<page id>_<job id>_page.mp3; db.edit the page: audio, last_modified_at = now. Add a token_usage row: users_id from the story, entity "instant_story_page", entity_id the page id, image_jobs_id, type "story_audio", characters, estimated_cost_usd = cost_usd, provider and model from the record ("google-tts-via-gateway", the voice), result "success", attempt_number = job.attempt, completed_at now. Job complete, run success.
6. Not ok and retryable → job error_retry, retry_at = now + (retry_after_seconds, else $env.image_retry_base_backoff_seconds as an integer), priority + 10, as executor_page_image's retry branch; for code "KILL_SWITCH" also set attempt back by one so a switched-off gateway doesn't use up attempts. Not ok and not retryable → job error_terminal and a token_usage row with result "error". Both: run error with executor_result {status, code} only (small fields, never the audio or text).
7. The error and terminal handling sits outside the success branch, so a failed job never stays processing.

B. "ai pipeline/image_worker_tick": add a branch for job_type "page-audio" exactly like the page-image branch (executor_runs row with executor_name "executor_page_audio" and job_type "page-audio", async-shared dispatch of executor_page_audio, the same dispatch-failure catch). The kill switch, throttle and reaper stay as they are (so image_workers_enabled also pauses narration).

C. "ai pipeline/orchestrator_story_images": after the page-image loop, for each page that has no page-audio job yet, add an image_jobs row: job_type "page-audio", status "queued", instant_stories_id, instant_story_pages_id, priority 60 (ahead of page pictures: each narration takes seconds), attempt 0, max_attempts 5, locked_until now, retry_at now. Count them in jobs_created. Query existing jobs with job_type in ["page-image", "cover-image", "page-audio"].
```
`db.add`/`db.edit` without `enforce_hidden_fields = false` in all new code ([[backend-xano]]); the existing lines in the copied branches can stay until the pre-launch sweep.

## R5: story detail (explicit output, audio, reading)
```
Change GET /instant_stories/{id}. Keep the safeguarding branch, the visibility precondition, characters, phonics and the parent approval fields exactly as they are.
1. Replace |set:"":$story (the whole record) with an explicit list of story fields: id, user_profiles_id, title, subtitle, synopsis, user_prompt, theme_id, artwork_style_id, status, status_moderation, total_pages, images_remaining, cover_image (as {url}, like the list's "cover_image.url"), parental_approval_required, parent_approved, phonics_phase_stage_id, generation_started_at, completed_at, created_at, last_modified_at; then theme, artwork_style, pages, characters, blocked_kind and phonics as today. blocked_reason, approved_by_profile_id, approved_at, approval_rejected_at and approval_state stay in the parent block only (as today). Nothing else from the record (no data_models_id, story_pdf, is_public, Views, is_deleted, deleted_at, users_id).
2. Pages: add "audio.url" to the output list (null when not narrated yet).
3. reading: the reading_progress row for this story and $auth.extras.active_profile.id → {last_page, read: read_at != null, last_read_at}; null when there's none.
```
Field list checked 08/12 against what the app reads from the detail today (011 chat and making screens, 1106 cover, 010 approval review). Then `pnpm run update:openapi`; the app records the new shape in `api/openapi/overrides.yaml` with a fixture.

## R6: Bookshelf list (reading per story)
```
Change GET /instant_stories (list). Keep every filter, the visibility rule, approval_state, the child's redacted awaiting cards and the in_progress and Draft branches exactly as they are.
1. Load the active profile's reading_progress rows for the story ids in the response in one db.query (guard the empty list with a count check).
2. Add reading {last_page, read, last_read_at} (null when none) to each full item. Redacted awaiting cards get nothing extra.
```

## R7: reading progress
```
New POST /instant_stories/{id}/reading. Authentication required (users). Inputs: int last_page (required, min 0), int seconds (required, min 0).
1. $auth.extras.active_profile.id must be present, else fail closed as other story endpoints do.
2. Load the story with the same visibility rule as GET /instant_stories/{id} (a child: their own, passed or parent-approved; a parent: any on the account; safeguarding stories never). Not visible → notfound payload {code "STORY_NOT_FOUND"}. status !== "Done" → inputerror payload {code "STORY_NOT_READY", message "This story isn't ready yet."}.
3. Clamp: last_page to 0..total_pages; seconds to 0..600 (one report never adds more than 10 minutes).
4. Find the reading_progress row for (active profile, story). None → db.add with users_id $auth.id, user_profiles_id the active profile, instant_stories_id, last_page 0, seconds_read 0, times_finished 0.
5. finished = last_page === total_pages && row.last_page < total_pages. db.edit: last_page, seconds_read = row.seconds_read + seconds, last_read_at = now; if finished: times_finished + 1, and read_at = now when read_at is null.
6. Return {reading: {last_page, read: read_at != null, last_read_at}}.
No log events, no alerts. Request history off (it records children's activity).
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
2. Delete test/tts_spike.
```

## R11: target words for "Show the sounds"
```
Two changes. Change nothing else. Do this together with, or after, the gpt-6-luna switch of the story-text record (strict structured outputs), so the story-text schema changes once.
1. Table "instant story pages": add phonics_words (json, nullable).
2. The default "story-text" data_models record and generate_story_page_text: when the story has a phonics focus (phonics_phase_stage_id set), each page in the output schema also returns phonics_words: [{word, grapheme}], the words on that page that use one of the focus graphemes for that sound (e.g. {"word": "rain", "grapheme": "ai"}; never "said" for "ai"), and only graphemes from the list given. Add to the phonics line of the prompt: "For each page, list the words you used that practise these graphemes, with the grapheme each one practises." Stories without a focus: phonics_words is an empty list. Save it on each page.
3. In the save step, drop any item whose word isn't in that page's text or whose grapheme isn't in the focus list.
4. GET /instant_stories/{id}: add "phonics_words" to the pages output list (R5).
```
Postman: 9F gains a check that a phonics story's pages have `phonics_words`, each word present in the page text.

## Postman folder 10 (Bookshelf and reader)

Gate with env `runReaderTests`. Uses the confirmed `test_mode` account with a Done story (fixture `readerStoryId`; let `test/reset_fixtures` clear its `reading_progress` rows) and a child profile.

- **10A Detail:** 10A-1 parent `GET /instant_stories/{id}` → 12 pages in order, each with `audio` (a URL once narrated), and none of `data_models_id`, `story_pdf`, `users_id`; 10A-2 the same as the child → no `blocked_reason`, `approved_by_profile_id`, `approved_at`, `approval_rejected_at`; 10A-3 another account's story → 404 `STORY_NOT_FOUND`.
- **10B Reading:** 10B-1 `…/reading {last_page 3, seconds 40}` → `read` false, `last_page` 3; 10B-2 `{last_page 12, seconds 90}` → `read` true; 10B-3 `{last_page 99, seconds 99999}` → `last_page` 12, seconds clamped (check `seconds_read` grew by at most 600 in the database); 10B-4 the child's progress on the same story is separate (child `GET` shows `reading` null until it reports); 10B-5 a Draft or In Queue story → `STORY_NOT_READY`; 10B-6 a list call shows `reading` on that story.
- **10C Delete:** 10C-1 child deletes a Done story → `PARENT_PROFILE_REQUIRED`; 10C-2 child deletes own Draft → 200; 10C-3 parent deletes a Done story → 200 and it leaves the list; 10C-4 missing id → 404 `STORY_NOT_FOUND`.
- **10D Narration (by hand, with `runMakeTests`):** make a story, then within a few minutes every page has `audio`, `token_usage` has 12 `story_audio` rows with `characters` and a cost, and the story still reached Done on its pictures alone; with `image_workers_enabled` off, no page-audio job uses up an attempt.
- **Existing folders:** folder 9 and 7 read `GET /instant_stories/{id}`; re-run them after R5 (the explicit output list could drop a field a test asserts).

## Later (not 012)

- Stored audio moves to signed links with the images (MI cut-over for new files, M9 for older ones).
- Regenerating a story's narration after a voice change: R9 with a "replace" flag, if ever needed.
- If reading stats are ever shown to parents, that's a product decision and a privacy-notice change first.

