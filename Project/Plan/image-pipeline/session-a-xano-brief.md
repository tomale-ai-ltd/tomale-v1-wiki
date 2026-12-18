---
type: plan
title: "IP-10 Xano Session A: gateway image jobs, callback webhook, signed image reads (A0–A12) and Postman folder 10"
project: tomale-rn-v1
status: draft
date: 2026-12-17
last_verified: 2026-12-17
related:
  - "[[IP-10-xano-session-a]]"
  - "[[005-batches-worker-brief]]"
  - "[[generate-story-images-through-a-cloud-run-gateway-with-xano-callbacks]]"
  - "[[serve-signed-image-urls-from-cut-over]]"
  - "[[regenerate-borderline-images-then-fail]]"
  - "[[follow-one-redirect-from-the-xano-file-host-for-reference-images]]"
  - "[[move-character-pictures-to-the-gateway-before-launch]]"
---

# Session A: Xano side of the image pipeline

Paste one prompt at a time into Xano AI, in order. Send Claude the Xano AI's summary (or the code) before publishing each; Claude diffs it against the mirror. Checked against the Xano mirror at `6c69114` (sync 13/12) and the gateway contract **0.3.0** (`contracts/gateway.openapi.yaml`, examples in `contracts/examples/`). Refusals follow 011/012: `inputerror` (400) with `payload: {code, message}`; strict comparisons everywhere.

**What Session A does:** builds the gateway path, proves it end to end, then **switches it on** (A13). There are no live users, so Session A and the old Session B (cut-over) are one session ([[merge-session-a-and-cut-over-and-drop-the-image-migration]], Kyle 17/12). Pages and covers go to the gateway, results come back through a signed webhook, and stored S3 keys are read back as 1-hour signed URLs. **What it doesn't do:** move character pictures (IP-18, next), touch page audio, or migrate older images (dropped; chosen test-account stories are regenerated with A10 instead).

**Environment:** the current Xano workspace is dev (Kyle 08/12), so everything points at the **dev** gateway, the **dev** signer and the **dev** bucket. Prod is a later clone with prod values.

**Before you start (gates):**
- Gateway PRs merged and dev green: AWS credentials refresh (lazy STS), image format (3:2 / 2K required). The golden smoke passed 13/13 on 17/12.
- 012's Xano R1–R4 are published already, or wait until after Session A. Don't interleave: both edit `image_worker_tick`, the reaper and the executors.
- Snapshot the workspace.

## A0: spike (test functions, no schema change)

Proves the two risky pieces before anything is built on them. Request history off on both.
```
Create two custom test functions. Change nothing else. Request history off (history = 0): they use secrets.

test/signer_spike — input text key (default "images/stories/648/179750416972801-1.png").
1. Body: build the JSON string {"keys":[<key>]} once, in a lambda (JSON.stringify), and keep that exact string.
2. Timestamp: Unix epoch seconds as a string. Signature: in the same lambda, Node crypto createHmac("sha256", $env.xano_to_signer_hmac).update(timestamp + "." + body, "utf8").digest("hex").
3. api.request POST $env.image_signer_url (no path; the function URL itself), timeout 10, headers "Content-Type: application/json", "X-Tomale-Timestamp: <timestamp>", "X-Tomale-Signature: <signature>", sending the exact body string as the raw request body (the same way gateway/tts does).
4. Return {status, expires_at, url} from the response ({"urls": {<key>: <url>}, "expires_at": <unix>}). Don't log the URL anywhere else.

test/callback_verify_spike — an API endpoint in the webhooks group, POST /test/callback_verify.
1. util.get_raw_input to get the exact raw body string; read headers X-Tomale-Timestamp and X-Tomale-Signature.
2. In one lambda: recompute createHmac("sha256", $env.gateway_to_xano_hmac).update(timestamp + "." + raw, "utf8").digest("hex"); compare with crypto.timingSafeEqual on equal-length buffers (unequal length = mismatch); check |now - timestamp| <= 300.
3. Return {valid: true|false, reason: "ok"|"INVALID_SIGNATURE"|"STALE_TIMESTAMP"}. Return nothing else from the body.
```
Pass: the signer spike returns 200 and a `https://d3534gub1wyzml.cloudfront.net/images/stories/648/…?Expires=…&Signature=…&Key-Pair-Id=…` URL that opens the image in a browser; the callback spike returns `valid: true` for a Postman request signed in a pre-request script with the same secret, and `INVALID_SIGNATURE` for a tampered body. Delete both after A7 and A9 pass.

**Also check in A0 (ask Xano AI, no build):** how `docgen` sends page and cover images to Papermill (URL or bytes) and **how long after the call Papermill fetches them**. Signed URLs last 1 hour; if Papermill fetches later than that, A9 needs a different approach for print.

## A1: environment variables (Kyle, by hand)
Values are secret: copy them straight to the clipboard, never into chat or notes.
- `image_gateway_url` — exists (dev gateway).
- `xano_to_gateway_hmac` — exists.
- `gateway_to_xano_hmac` — new. `gcloud secrets versions access latest --secret=gateway-to-xano-hmac --project=tomale-image-dev | pbcopy`, paste into Xano, then clear the clipboard.
- `image_signer_url` — new: `https://3rc6tboes7gevzh7623bwwx5wq0ldfmu.lambda-url.eu-west-2.on.aws/` (dev; not secret).
- `xano_to_signer_hmac` — new. `aws secretsmanager get-secret-value --secret-id xano-to-signer-hmac --region eu-west-2 --profile tomale-dev --query SecretString --output text | pbcopy`, paste, clear.
- `image_gateway_enabled` — new, `"false"`. The kill switch: when false, nothing is sent to the gateway even if a gateway record is the default.
- `image_gateway_lease_seconds` — new, `1500` (longer than the worker's 1200-second claim lease).

## A2: schema
```
Schema change only. Don't change any endpoint or function. Suggest a snapshot first.
1. Table image_jobs: add "dispatched" to the status enum (keep the existing values). Add text gateway_batch_id (nullable).
2. Table "instant story pages": add text image_s3_key (nullable).
3. Table "instant stories": add text cover_image_s3_key (nullable).
4. Table executor_runs: add json gateway_result (nullable). (executor_name is free text already.)
5. Table token_usage: no change if provider and model are free text; otherwise allow provider "vertex".
6. Table "data models": add "moderation-image" to the type enum if it isn't there.
```
Then `pnpm run update:datamodel` in Cursor (app repo) so the generated data model stays current.

## A3: data model records (no code change)
Add three rows, all `status "active"`, **`is_default false`** (Session B flips the page and cover defaults):
1. **Page image, gateway:** type `story-page-image`, slug `tomale_story_page_image_gateway_v_2_0`, version `2.0`. `prompt_template` and `output_schema` from `contracts/examples/page-image.v1.json` in the gateway repo. `model_settings` from the same file **plus** `"route": "tomale_gateway"`. It must carry `"aspect_ratio": "3:2"` and `"image_size": "2K"` (the worker refuses a page or cover job without them).
2. **Cover image, gateway:** type `story-cover-image` (or the cover type you use today), slug `tomale_story_cover_image_gateway_v_2_0`, from `contracts/examples/cover-image.v1.json`, same `route`, ratio and size.
3. **Image moderation:** type `moderation-image`, slug `tomale_moderation_image_v_1_0`, version `1.0`, from `contracts/examples/moderation-image.v1.json`, `is_default true` (it's only used by the gateway path).

**Add to both page and cover prompt templates** (Kyle 17/12, print crop): "Keep the main characters and key details within the central 85% of the width; the left and right edges may be cropped in print." Keep "no text or lettering in the image".
The existing OpenAI page and cover records stay the defaults and become the fallback ([[keep-openai-image-record-as-fallback-provider]]).

## A4: build one job's payload
```
Create function gateway/build_image_job. Inputs: int image_jobs_id, int executor_runs_id. Returns one job object for the gateway batch, exactly per contracts/gateway.openapi.yaml 0.3.0 (PageBatchJob or CoverBatchJob). Read-only: it changes no rows.
- image_jobs_id, attempt (the job's current attempt), executor_runs_id, job_type ("page-image" or "cover-image"), use_reference true, instruction null.
- data_model: the active record of that type whose model_settings.route == "tomale_gateway" (if several, prefer is_default true, then the highest id; none → stop with error GATEWAY_RECORD_MISSING). Don't require is_default: the gateway records stay non-default until A13. Snapshot {id, slug, version, model_settings, prompt_template, output_schema}.
- inputs for a page: page_text, page_number, synopsis, characters, artwork_style, theme. For a cover: title, subtitle (null if none), synopsis, characters, artwork_style, theme.
- characters: at most 4 (the page's own characters if the story records them, else the story's characters in their order). Each {id, name, attributes: {physical_description, primary_attributes, face_attributes, eyes_attributes, hair_attributes, clothing_attributes}, reference_image_url: the character's cover_image.url or null, reference_image_s3_key: null}. Keep a character with no cover image (url null); the contract needs at least one character. physical_description is a string ("" if empty); each *_attributes is an object ({} if empty).
- artwork_style: {description, positive_prompt: image_prompt_positive, negative_prompt: image_prompt_negative, sample_image_url: sample_image.url or null}.
- theme: {name, keywords: a list of strings (split the stored keywords if they're one string)}.
Strings never null where the contract says string (use ""). No extra keys (the contract sets additionalProperties false).
No page text, names or descriptions go into logs.
```

## A5: send to the gateway
```
Create function gateway/dispatch_image_jobs. Input: int[] image_jobs_ids (1–20, same story), int instant_stories_id. Request history off (history = 0): it uses a secret. No page text, names, payloads or signatures in logs or executor_runs.
1. Stop with {accepted: 0, rejected: 0, status: "disabled"} unless $env.image_gateway_enabled == "true". Change nothing.
2. moderation_model: the active moderation-image record with is_default true whose model_settings has judge_model; snapshot {id, slug, version, model_settings, prompt_template, output_schema}. None → stop with MODERATION_RECORD_MISSING and change nothing.
3. For each job: set attempt = (attempt or 0) + 1; if attempt > max_attempts → status "error_terminal" and skip it. Add an executor_runs row (executor_name "gateway_dispatch", job_type, status "queued", image_jobs_id, started_at now). Call gateway/build_image_job inside try_catch: on error → job "error_terminal", executor_runs status "error", executor_result {code, message} from the error; skip it. Otherwise add the job to the batch.
4. If no jobs are left, return without calling the gateway.
5. batch_id = "story-" ~ instant_stories_id ~ "-" ~ now (epoch ms). Body {batch_id, instant_stories_id, jobs, moderation_model}.
6. Sign and send exactly like gateway/tts (one lambda builds body + timestamp + signature with $env.xano_to_gateway_hmac; params = the raw body string): POST $env.image_gateway_url ~ "/v1/batches", timeout 30, inside try_catch.
7. On 202: each accepted job (including duplicate true) → status "dispatched", gateway_batch_id = batch_id, locked_until = now + $env.image_gateway_lease_seconds. Each rejected job → status "error_terminal", its executor_runs status "error", executor_result {code, message}.
8. On 400: every sent job → "error_terminal" (the payload is wrong; retrying won't fix it), executor_runs error with the response code and message.
9. On 401, 503 (KILL_SWITCH), any other status, or a network error/timeout: every sent job → "error_retry", retry_at = now + $env.image_retry_base_backoff_seconds, executor_runs error. Never leave a job "processing".
10. Return {accepted: count, rejected: count, status: the HTTP status, or 0 on network error}.
Add tests with mocks: disabled → nothing changes; 202 with one accepted and one rejected; 503 → error_retry; 400 → error_terminal.
```

## A6: route jobs to the gateway (orchestrator, tick, reaper)
Written by Claude on 18/12 (Xano AI was unavailable); drafts in `xano-drafts/`, based on the mirror at 6c69114:
1. New `gateway/route_active`: true when `image_gateway_enabled` is "true" and the default active story-page-image record has `route == "tomale_gateway"`.
2. `ai pipeline/orchestrator_story_images`: when the route is active, claims this story's queued page and cover jobs (status "processing", short lease, so the tick can't take them) and sends them to `gateway/dispatch_image_jobs` (the whole book at once, max 20 per call). Anything dispatch didn't settle goes back as error_retry for the tick.
3. `ai pipeline/image_worker_tick`: when the route is active, claimed page and cover jobs skip the tick's attempt increment and the OpenAI executors; they're dispatched per story at the end of the tick. Leftovers are released with backoff. Reaper: "dispatched" jobs past `locked_until` + grace → error_retry, attempt unchanged. "dispatched" isn't counted in the throttle. Page-audio and character-image are unchanged.
With the switch off, both functions behave as before.

## A7: the callback webhook
```
Create an API endpoint in the webhooks group: POST /image_jobs/result. No auth (it's verified by HMAC). Request history off.
1. util.get_raw_input; verify exactly as test/callback_verify_spike (gateway_to_xano_hmac, timingSafeEqual, 300 s window). On failure return 401 with {code: "INVALID_SIGNATURE"|"STALE_TIMESTAMP"} and change nothing.
2. Parse the body (CallbackRequest, contract 0.3.0). Get the image job. Return 200 {ok: true, ignored: true} and change nothing if: the job doesn't exist, the job's attempt != body.attempt, or the job is already "complete" (idempotent).
3. status "complete": for a page-image, set instant_story_pages.image_s3_key = storage.s3_key (leave image as it is); for a cover-image, set instant_stories.cover_image_s3_key. Job → "complete", locked_until now. executor_runs → "success", completed_at, gateway_result = {status, provider, model, timings, moderation: {enforcement, judge}} (no prompt text). Add a token_usage row: type "story_image", provider and model from the body, input_tokens/output_tokens/estimated_cost_usd from usage, result "success", attempt_number, completed_at.
   Recount images_remaining as pages with image == null AND image_s3_key == null; then run story_completion_check (async).
4. status "error_retry": job → "error_retry", priority + 10, retry_at = now + max(error.retry_after_seconds, image_retry_base_backoff_seconds), locked_until now. executor_runs error. token_usage row if usage is present (result "error").
5. status "error_terminal": job → "error_terminal". executor_runs error with the error code and message. token_usage row if usage is present. If error.code == "MODERATION_BLOCKED" and moderation.enforcement == "flag_account": add moderation_flags {users_id, instant_stories_id, type "image", kind "flag_account", categories_triggered from moderation.rekognition_labels and judge defects}.
6. Return 200 {ok: true} quickly (the gateway waits 20 seconds).
```
Then tell Claude the full URL of this endpoint: the gateway's dev `callback_url` is switched from the dev test receiver to it (a small gateway PR, Cursor).

## A8: count S3 keys as images
Audit (Claude, 18/12, mirror 6c69114): the only "missing image" test is the images_remaining recount in `ai pipeline/executor_page_image` (line ~491). `story_completion_check` reads images_remaining only. A7 already counts S3 keys. Change that one where clause to also require `image_s3_key == null`, so a story that mixes gateway and OpenAI pages still completes. Image URLs for display and PDFs are A9.
Also (Kyle 18/12, option A): `story_completion_check` requires a cover (`cover_image` or `cover_image_s3_key`) before Done, because the gateway no longer guarantees the cover lands first. A terminally failed cover then leaves the story In Queue, the same as a failed page (open point below).

## A9: signed reads
```
1. Create function media/sign_keys. Input: text[] keys (0–50). Returns an object {key: url}. Empty input → {}. Signs with $env.xano_to_signer_hmac exactly as test/signer_spike. On any failure return {} and log only {status, key_count} (never a URL). Request history off.
2. Everywhere the app or print reads a page image or a story cover, use the S3 key first: url = signed[key] if the record has an S3 key, else the existing native URL (older stories keep working until M9). One sign_keys call per request (collect all keys first, max 50; for more, call in chunks of 50).
   At least: GET /instant_stories/{id} (cover + every page), GET /instant_stories (list covers), and the docgen PDF functions (cover and inner pages). List every endpoint and function that reads image.url or cover_image.url and say which you changed.
3. Character pictures are unchanged (they stay on Xano storage until IP-18).
```

## A10: test dispatch (for shadow testing before Session B)
```
Create function test/dispatch_story_to_gateway. Input int instant_stories_id. For that story only, regardless of image_gateway_enabled and the default records: create fresh cover-image and page-image jobs (attempt 0) and call gateway/dispatch_image_jobs with them, using the gateway records by slug. Don't touch the story's existing images or jobs. Request history off.
```
Used to run real stories through the gateway before anything is switched on (IP-11 shadow mode).

## A11: Postman folder 10 (gateway; folder 9 is make-a-story 011)
In `_tests`, new folder 10, with collection variables for the HMAC secret (set by Kyle, not committed) and a pre-request script that signs each callback body (CryptoJS HmacSHA256 over `timestamp + "." + body`):
1. Callback bad signature → 401 INVALID_SIGNATURE; old timestamp → 401 STALE_TIMESTAMP; nothing changed.
2. Callback complete for a fixture page job → 200; page has image_s3_key; job complete; token_usage row added.
3. The same callback again → 200 ignored; no second token_usage row.
4. Callback with the wrong attempt → 200 ignored.
5. error_retry → job error_retry with retry_at in the future.
6. error_terminal MODERATION_BLOCKED + flag_account → job error_terminal; moderation_flags row.
7. Story detail for that story → the page URL is a CloudFront signed URL; an older story still returns its native URL.
8. Kill switch: image_gateway_enabled "false" → test dispatch is refused (A5 step 1 returns disabled) — only if A10 honours the switch; otherwise skip.
Then the full `_tests` regression (all folders) green.

## A12: end-to-end (Kyle)
1. Pick a real dev story. Run test/dispatch_story_to_gateway on it.
2. Watch it complete (Cloud Tasks / worker logs) and the callbacks land (executor_runs, image_jobs).
3. Open the story on the phone: pictures load (signed URLs), 3:2 landscape, the reader is fine, and the cover shows on the Bookshelf.
4. Order flow: generate the PDF for it (dev) and check the images appear in the proof.

## A13: switch on (Kyle, after A12 passes)
1. Make the gateway page and cover records the defaults (`is_default true`) and set the OpenAI page and cover records `is_default false` (keep them `active`: they're the fallback).
2. Set `image_gateway_enabled` to `"true"`.
3. Create one new story in the app and watch it finish through the gateway (target: about 1–2 minutes instead of 10–15).
4. Regenerate the chosen test-account stories (Postman fixtures and any demo stories Kyle lists) with test/dispatch_story_to_gateway, so their pictures move to S3.
5. Rollback, if needed: `image_gateway_enabled` "false" and the OpenAI records back to default. Rehearse it once (IP-17).
6. Rewrite [[image-generation-flow]] from [[image-pipeline-future-state]] (pending update).

**Done when:** A0–A13 pass, Postman folder 10 and the full regression are green, the snapshot is taken first, the gateway's dev callback URL points at A7, and new stories use the gateway. The launch gate G2 (load test, chaos tests, security review, printed proof, rollback drill) still runs before the public launch, on this setup.

## Open points for Session A
- Papermill fetch timing vs 1-hour signed URLs (A0 check).
- **Before launch:** a story whose page or cover ends `error_terminal` stays "In Queue" for ever. Needs a failed story state, a parent alert and possibly a refund (own small piece of work).
- What happens to a story today when one page ends `error_terminal` (does it ever leave "In Queue"?). Not changed here; note it for Session B.
- Character pictures move to the gateway after cut-over ([[move-character-pictures-to-the-gateway-before-launch]]); until then reference images are Xano `/vault/` URLs, which the worker follows one redirect for.
