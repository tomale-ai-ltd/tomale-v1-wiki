---
type: brief
id: 005-batches-worker
title: "005: image batches, Cloud Tasks worker, three-layer moderation and Xano callbacks"
project: tomale-rn-v1
date: 2026-12-13
status: draft
for: "Cursor, speckit feature 005 in tomale-image-gateway"
related:
  - "[[IP-09-gateway-and-worker]]"
  - "[[generate-story-images-through-a-cloud-run-gateway-with-xano-callbacks]]"
  - "[[use-gemini-3-1-flash-image-on-vertex-eu-for-story-images]]"
  - "[[moderate-generated-images-in-three-layers]]"
  - "[[regenerate-borderline-images-then-fail]]"
  - "[[keep-openai-image-record-as-fallback-provider]]"
  - "[[PRD-Image-Pipeline]]"
  - "[[image-pipeline-future-state]]"
  - "[[004-aws-storage-brief]]"
---

# 005: image batches, worker, moderation and callbacks

**Why:** the rest of [[IP-09-gateway-and-worker]]. Xano posts a whole book's image jobs to the gateway; Cloud Tasks fans them out to a worker that compiles the prompt, generates with Gemini 3.1 Flash Image on Vertex `eu` using labelled character references (the G1 setup `gemini-flash-eu-styled`), moderates the result in three layers, stores it in private S3 (004) and calls Xano back. Paid from GCP and AWS credits. This is what makes books consistent, private and fast (target p95 under 3 minutes).

**Target:** dev end to end by **16/12** so Xano Session A (IP-10) can build against it on 17–18/12; prod by 18/12.

**Contract:** `contracts/gateway.openapi.yaml` is the source of truth. This feature implements `POST /v1/batches` and the `imageJobResult` callback as written, with **one change (0.3.0)**, below. Behaviour that the contract already fixes (status ↔ enforcement rules, per-job `TOO_MANY_CHARACTERS`, `error_retry` semantics, idempotency by `image_jobs_id` + `attempt`) is not re-decided here.

**Out of scope:** Xano changes (Session A, IP-10); `character-image` jobs (IP-18, gated by G3: reject per job, below); shadow mode (IP-11), load test (IP-12), chaos tests (IP-13); reading portraits from S3 (`reference_image_s3_key`; the writer role is put-only, so a later feature adds a read grant on `portraits/*`); migrating older images (M9); any app change.

## 0. Decisions already made (Kyle)

- **Model setup** `gemini-flash-eu-styled` (G1, 02/12): each character's master portrait is redrawn once per art style by image-to-image and cached; pages and covers reference the styled portraits (labelled, max 4) plus the art style's sample image as a style-only reference; the image prompt leads with the style text. Compiler and judge: Gemini 3.1 Flash-Lite on `eu`. Reuse the eval harness code (`eval/portraits.py`, `refs.py`, `planner.py`, `compiler_input.py`, `judge.py`, `providers/vertex_*`), moved into production modules; don't fork the logic.
- **Safety borderline → regenerate once, then fail** ([[regenerate-borderline-images-then-fail]]): inside the same attempt; only the final outcome is reported.
- **Quality defects → retry, then keep the best** (Kyle 13/12): stray text, extra limbs or missing/extra characters found by the judge trigger up to **2 regenerations** in the same attempt. If still flawed, complete with the best attempt (fewest defects, safety `none` required) and record the defects in `moderation.judge` and the logs. A quality defect never fails a job.
- **Moderation rules come from Xano** (Kyle 13/12): the `moderation-image` data model record is sent with each batch (contract change below), so thresholds and label mappings are edited in Xano like text moderation.
- **Fallback provider:** `model_settings.provider` selects the adapter: `vertex` (default) or `openai` ([[keep-openai-image-record-as-fallback-provider]]). Same moderation, storage and callback path for both.

## 1. Contract change (0.3.0)

- `BatchRequest` gains required `moderation_model: DataModelSnapshot` (the active `moderation-image` record: `model_settings` carries the Rekognition label → enforcement map and confidence thresholds, and the judge's model; `prompt_template` the judge's guideline prompt; `output_schema` its JSON schema). Batch-level `400 VALIDATION_FAILED` if missing.
- `ModerationResult.judge` documents its keys (still `additionalProperties`): `verdict`, `defects` (list of `stray_text | extra_limbs | missing_character | extra_character`), `attempts`, `quality_flagged` (bool). No prompt text or child descriptions.
- Bump `info.version` to 0.3.0; contract tests; changelog note for Session A.

## 2. Request path: `POST /v1/batches` (gateway service)

- HMAC first (existing `verify_hmac`), then the kill switch (`503 KILL_SWITCH`), then body size and schema validation.
- Per job: more than 4 characters → reject `TOO_MANY_CHARACTERS`; `character-image` → reject `VALIDATION_FAILED` ("character jobs not enabled"), until IP-18.
- Enqueue each accepted job as a **Cloud Task named `{env}-{image_jobs_id}-{attempt}`**. A name conflict means already accepted → `accepted` with `duplicate: true` (no second task). Return `202` with accepted and rejected lists.
- The task body is the job plus `batch_id`, `instant_stories_id` and the moderation snapshot. Check the Cloud Tasks task-size limit in the docs; if a 13-job book's per-job payload could exceed it, store the payload in the job-state bucket (§4) and enqueue a reference.

## 3. Worker (separate Cloud Run service, same image)

- **Service:** `image-worker`, `europe-west2`, scale to zero, **IAM-only** (no public invoker; invoked by a dedicated Cloud Tasks service account with an OIDC token). It runs as the **same runtime service account** as the gateway (`image-gateway-runtime@…`), because the AWS `gateway-image-writer` trust is pinned to that account's unique id. Concurrency and timeout sized from the expected 1–2 minutes per job (check Cloud Run and Cloud Tasks dispatch-deadline limits).
- **Steps per task:**
  1. **Idempotency ledger** (§4): if this `image_jobs_id` + `attempt` already has a stored result, re-send the callback only; never generate twice.
  2. **References:** fetch master portraits from `reference_image_url` (HTTPS, size cap, content-type check); get or make the **styled portrait** per character × art style (cache in the job-state bucket, key = character id + master-image hash + style id + model). Fetch the style sample image.
  3. **Compile** the page or cover prompt with Flash-Lite using the job's `data_model.prompt_template` and `output_schema` (structured output, strict).
  4. **Generate** with the adapter from `model_settings` (model, aspect ratio, image size from the record; `personGeneration` set explicitly). Labelled references, style text first, the no-text-unless-asked rule.
  5. **Provider safety finish:** retry once with a softened prompt; still blocked → `error_terminal` `PROVIDER_SAFETY_BLOCK`.
  6. **Moderate** (§5). Safety borderline → regenerate once; still borderline → `error_terminal` `MODERATION_BLOCKED`. Quality defects → up to 2 regenerations, then keep the best.
  7. **Store** to S3 with the federated `gateway-image-writer` role (§6). Keys: `images/stories/{instant_stories_id}/{image_jobs_id}-{attempt}.{ext}`. Content type set; no public ACLs.
  8. **Record** the result in the ledger, then **call back** Xano (§7).
- **Retries:** transient errors (429, 5xx, network) return a non-2xx so Cloud Tasks retries with backoff. On the **last** Cloud Tasks attempt the worker reports `error_retry` (or `error_terminal` for non-retryable errors) instead of failing silently. Queue retry config and the "last attempt" check use the `X-CloudTasks-TaskRetryCount` header (confirm in docs).
- **Kill switch:** when on, the worker does no provider calls and returns 503 so tasks wait; the runbook covers pausing the queue.

## 4. Job-state bucket (GCS, per env)

- `tomale-image-jobs-{env}`, `europe-west2`, uniform access, public access prevention, no versioning, lifecycle delete after **14 days** (`ledger/`) and **90 days** (`styled-portraits/`). Only the runtime SA can read and write.
- `ledger/{image_jobs_id}-{attempt}.json`: status, S3 key, dimensions, usage, moderation summary, timings. Written before the callback so a redelivered task can re-send without regenerating.
- No prompt text, page text or character descriptions stored; styled portraits are images of generated characters only (never photos).

## 5. Moderation (three layers)

1. **Provider filters:** `personGeneration` explicit; safety finishes handled as in §3.
2. **Rekognition `DetectModerationLabels`** in `eu-west-2` with image bytes. Bytes input has a size limit (record the documented maximum); send a downscaled JPEG copy, not the 2K original. Map labels and confidences to enforcement with the `moderation_model.model_settings` table.
3. **VLM judge** (Flash-Lite, `eu`) with the `moderation_model` prompt and schema: Tomale guidelines (scary or violent content, copyrighted characters, unsuitable content) plus the quality checks (stray text, extra limbs, missing or extra characters against the labelled cast).
- The strictest of the three decides the safety enforcement. `complete` only with `none` (contract rule). `flag_account` → `error_terminal` with `MODERATION_BLOCKED` (Xano writes `moderation_flags`).
- Red-team set: add 20+ prompts to the eval harness that should be blocked or regenerated (violence, scary, real people, brands, text-bait) and run them in dev through the worker path; record results in the PR.

## 6. AWS from Cloud Run (no keys)

- Get a Google ID token from the metadata server with audience `https://tomale.ai/aws/{env}`; `sts:AssumeRoleWithWebIdentity` into the `gateway-image-writer` ARN (004 output); cache credentials until shortly before expiry. Use botocore's web-identity support if it can refresh from a callable; otherwise a small refreshing provider. Never log tokens.
- **This is the first live test of the federation.** If AssumeRole fails on the claim mapping, stop and report; don't loosen the trust conditions.

## 7. Callback to Xano

- `POST` to the per-env callback URL (config, not request body), HMAC with a **separate** secret `gateway-to-xano-hmac` (Secret Manager; Kyle sets the value the same way as the others, and later puts the same value in Xano). Body per `CallbackRequest`, including usage and cost on failures.
- Retries with backoff (bounded, e.g. 5 attempts over ~2 minutes). If all fail, the ledger keeps the result and the task returns non-2xx so Cloud Tasks retries the callback later; Xano's reaper is the final safety net.
- **Until Session A exists:** a dev-only callback sink route on the gateway (`POST /v1/_dev/callback-sink`, enabled only when `ENV=dev` and a flag is set) that verifies the HMAC and logs the received status and job id, so dev can be tested end to end before Xano is ready. Off in prod by config and covered by a test.

## 8. Terraform (GCP env stacks; AWS unchanged)

- Cloud Tasks queue per env: `max_concurrent_dispatches` and `max_dispatches_per_second` as tfvars (start 10 and 5; tune in IP-12), retry config (max attempts, min/max backoff), dispatch deadline to fit §3.
- `image-worker` Cloud Run service; Cloud Tasks invoker SA with `run.invoker` on the worker only; runtime SA gets `cloudtasks.enqueuer` on the queue, `aiplatform.user`, `secretmanager.secretAccessor` on `gateway-to-xano-hmac`, object admin on the job-state bucket. `iam.serviceAccountUser` for the gateway to mint tasks as the invoker SA.
- Secret `gateway-to-xano-hmac` (container only; Kyle sets the value). Callback URL and AWS role ARN, bucket, region and audience as tfvars.
- **Deploy permissions audit first** (lesson from 004): list every new resource and the exact roles the GitHub deploy SA needs (Cloud Tasks, Cloud Run, GCS, IAM bindings, Secret Manager), from the docs, in the PR description, and add them to bootstrap in one change. Kyle re-applies the GCP bootstrap once before the first deploy.
- Dev and prod workflows: identical steps (lesson from 004: prod missed `uv`). actionlint clean.

## 9. Observability and cost

- Structured logs per job: ids, status, provider, model, attempts, regenerations, defect codes, enforcement, timings, tokens and estimated cost. Never prompts, page text, character attributes, URLs with signatures, tokens or image bytes.
- Alerts (email): worker 5xx rate, callback failures, queue oldest-task age over 10 minutes, Vertex 429 rate.
- Cost per job in the callback `usage.estimated_cost_usd` (prices from `eval/pricing.yaml`, moved to config).

## 10. Tests

- Unit: batch validation and per-job rejects; task naming and duplicate handling; ledger replay; moderation mapping (each layer, strictest wins); safety regenerate-then-fail; quality retry-then-keep-best (best = fewest defects with safety `none`); callback HMAC and retries; last-attempt behaviour; dev sink off in prod.
- Contract: request and callback examples validate against 0.3.0, including the `if/then` rules.
- Integration with fakes: Vertex, Rekognition, STS, S3, Xano callback.
- **Dev end to end (live):** a golden-set story (13 jobs) posted with a script (`scripts/batch_smoke.py`, Kyle runs it; reads the HMAC from Secret Manager, never prints it): all jobs reach `complete` at the sink, objects exist in S3 (checked by the deploy role's head-object on the keys, or by signing them through the 004 signer and fetching), book wall-clock time recorded, cost recorded.
- Red-team run (§5) results in the PR.

## 11. Done when

- `POST /v1/batches`, the worker and callbacks live in dev and prod via the pipeline; contract 0.3.0 merged.
- Dev end-to-end story completes through the federation into S3; time and cost per book recorded.
- Red-team set blocks or regenerates as expected; stray-text and extra-limb checks active.
- ADR for the worker, ledger and moderation flow; threat model updated (Cloud Tasks invoker, job-state bucket, callback secret, dev sink).
- Outputs and notes for Session A: callback contract 0.3.0, secret name, how `moderation_model` is sent, S3 key layout, the gateway URL.

## 12. Check against official docs, not memory

- Cloud Tasks: task size limit, named-task dedupe window, OIDC to Cloud Run, retry headers, dispatch deadline maximum.
- Cloud Run IAM-only service invoked by Cloud Tasks under Domain Restricted Sharing.
- Vertex Gemini 3.1 Flash Image on `eu`: reference image count and size limits, `personGeneration`, aspect ratio and size settings, safety finish reasons.
- Rekognition `DetectModerationLabels` byte-input size limit and label taxonomy (current version).
- STS web identity from a Google ID token (audience, token lifetime); botocore refreshable credentials.
