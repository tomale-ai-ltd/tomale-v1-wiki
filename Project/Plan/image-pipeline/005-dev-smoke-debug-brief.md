---
type: brief
id: 005-dev-smoke-debug
title: "005: first dev smoke — every task refused with 503, no generation"
project: tomale-rn-v1
date: 2026-12-14
status: open
for: "Cursor, debug workflow in tomale-image-gateway"
related:
  - "[[005-batches-worker-brief]]"
---

# 005 dev smoke: worker refuses every task with 503

## Summary

The first golden-set smoke (`scripts/batch_smoke.py`, main at `d6b93d7`, PR #31) ran in dev on 14/12 at about 18:48 UTC (run id `1797274106677`). The gateway accepted all 13 jobs (`202`, accepted 13, rejected 0), and Cloud Tasks delivered them to `image-worker`. **The worker answered every delivery with `503`**: no image was generated, no callback reached the dev sink, the smoke ended after 912 s with `generations=0` and cost `0`. The worker logs contain no explanation, because the worker's structured logging is never switched on.

## Evidence (collected by Kyle, read-only)

- Queue: `gcloud tasks list --queue=image-jobs` → each task `dev-179727410667701-1` … `-13-1`: 10 dispatch attempts, 0 responses counted, last status `UNAVAILABLE(14): HTTP status code 503`. Delivery and OIDC to the worker work (requests arrive with user agent `Google-Cloud-Tasks`).
- Worker request logs (`run.googleapis.com/requests`, revision `image-worker-00004-p2s`): `POST /` → `503`, response size 71 bytes, latency about 0.3 s, roughly every 10 s from at least 18:53 to 19:23. No `500` seen in the windows checked so far (18:53 onward).
- Worker stdout: only uvicorn access lines (`"POST / HTTP/1.1" 503`). No JSON `log_event` lines at all.
- Worker env (from `gcloud run services describe image-worker`): `CALLBACK_URL` = dev sink, `CALLBACK_HMAC_SECRET_RESOURCE` = `projects/594239202906/secrets/gateway-to-xano-hmac/versions/latest`, `CALLBACK_SINK_ENABLED=true`, `GCP_PROJECT_ID`, `JOB_BUCKET=tomale-image-jobs-dev`, `IMAGE_BUCKET`, `AWS_*`, `XANO_FILE_HOST=api.tomale.ai`, `CLOUDFRONT_DOMAIN`, `MAX_TASK_ATTEMPTS=10`, `TASK_DISPATCH_DEADLINE_SECONDS=960`, `LEDGER_LEASE_SECONDS=1200`. No `KILL_SWITCH` variable is visible.
- Secret: `gateway-to-xano-hmac` version 1 created by Kyle at about 16:20 (dev). The worker revision 00004 was deployed after that.
- The worker process started and listens (the deploy was green), so the startup `assume_writer` call to AWS STS succeeded: the Google → AWS federation works.

## Code findings (main `d6b93d7`)

1. **Worker logging is off (bug, certain).** `worker/__main__.py` builds the app and runs uvicorn but never calls the logging setup in `app/logging_utils.py` that the gateway uses. The root logger stays at WARNING, so every `log_event(...)` at info level from `tomale.worker` is dropped.
2. **`handle_task` returns 503 in five places before or around generation** (`worker/handle.py` about lines 84–132):
   - `callback_url` empty → logs `callback_url_missing` (dropped) → 503.
   - callback secret not loaded (`deps.load_callback_secret()` returns falsy) → logs `callback_secret_missing` (dropped) → 503.
   - kill switch on → 503.
   - ledger claim `backoff` (a fresh claim already exists) → 503 with **no log at all**.
   - `finished` but the callback resend failed → 503.
   Later 503s: a transient provider error before the last retry, and `_held` paths whose callback send fails.
3. `retry_count is None` returns 400, not 503, so the `X-CloudTasks-TaskRetryCount` header is arriving.

## Hypotheses, most likely first

0. **(Claude, after reading the code: most likely.) The dev sink can never verify the worker's callback, so every callback fails and every redelivery re-sends it.** `app/routes/callback_sink.py` verifies with `settings.callback_hmac_secret`, which comes only from the env var `CALLBACK_HMAC_SECRET`. The gateway has `CALLBACK_HMAC_SECRET_RESOURCE` set but never loads the secret from Secret Manager, so the sink checks against an empty secret and returns `401`. The worker then gets a non-2xx, keeps the result in the ledger, and returns `503`. Each later delivery finds the finished ledger entry, re-sends the callback (fast, about 0.3 s), gets `401` again and returns `503`. **That means the first attempts may have generated and stored images** (the smoke's `generations=0` only counts sink log lines). Check: gateway request logs for `POST /v1/_dev/callback-sink` → `401`; `ledger/` objects with an outcome in `tomale-image-jobs-dev`; objects under `images/stories/1/` in `tomale-images-dev`. Fix: the sink (and anything else on the gateway that needs the callback secret) loads it from `CALLBACK_HMAC_SECRET_RESOURCE` the same way the worker does, with a test that the sink accepts a callback signed by the worker's signer using a secret from the resource.


1. **The callback secret is not loading in the worker.** `load_callback_secret` may swallow an exception (permission, wrong resource format, or the `/versions/latest` path) and return nothing, so every task hits the secret check. This fits "503 on every delivery, about 0.3 s, no claim". Check what `load_callback_secret` does on error, and confirm the runtime SA's `secretAccessor` binding is on `gateway-to-xano-hmac` in dev.
2. **A first attempt claimed the ledger and then failed with an exception (500), and every later delivery backed off on the fresh 20-minute claim.** Fits the silent 503s; would show as a `500` plus a traceback near 18:48, and `ledger/{id}-1.json` objects in `tomale-image-jobs-dev` with a claim and no outcome. Kyle is pulling the 18:46–18:53 logs to confirm or rule this out.
3. **The callback to the dev sink fails** (sink HMAC mismatch: the sink verifies with a different secret than the worker signs with, or the sink rejects), so `finished`/`_held` return 503. Less likely, since the 503 comes back in 0.3 s and nothing was generated.

## What to do (debug workflow)

1. **Fix logging first** (certain bug): call the same logging setup in `worker/__main__.py` before building the app; add a test that a worker `log_event` reaches stdout as JSON. Log the `backoff` decision (`event=claim_backoff`, `claimed_at`, `image_jobs_id`, `attempt`). Make `load_callback_secret` log the failure reason (exception class and message, never the value).
2. **Read, don't guess:** use the evidence above and the 18:46–18:53 logs Kyle sends. If you need more, write the exact read-only command for Kyle (logs, `gcloud storage ls gs://tomale-image-jobs-dev/ledger/`, IAM policy reads). Agents don't run cloud commands.
3. Reproduce locally with fakes where possible: a worker with a missing or failing secret loader and a pre-existing fresh claim; assert the logged event and status.
4. Fix the root cause once it is confirmed. Keep the existing rules (secret never logged, claim and lease semantics, 4-generation cap).
5. Small PR(s); the First apply section is filled; no infra change unless the root cause is a permission (then list the exact grant and say whether bootstrap or the env stack changes, per `infra/PERMISSIONS.md`).
6. Kyle merges, waits for the dev deploy, and re-runs the smoke. Purge the old tasks first if they're still retrying (Kyle: `gcloud tasks queues purge image-jobs --location=europe-west2 --project=tomale-image-dev`). The ledger claims from run `1797274106677` don't matter: the next run uses new job ids.

## Also found (fix in the lazy STS PR, not here)

- `build_deps` assumes the writer role once at startup and builds a boto3 session from those **static** credentials. STS credentials expire (1 hour max), so S3 and Rekognition calls will start failing about an hour after each worker instance starts. The lazy STS fix must also refresh credentials (a refreshable session), not just defer the first call.

## Not in this debug

- The lazy STS fix (assume the writer role on first use, not at startup) is a separate, later PR.
- No change to the contract, the moderation rules or the Terraform layout unless the root cause requires it.
