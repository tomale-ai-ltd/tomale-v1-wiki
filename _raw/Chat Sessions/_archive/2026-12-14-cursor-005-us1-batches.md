---
date: 2026-12-14
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Analysis remediations, then batch accept through US1

## What changed
- Spec, plan, data-model and tasks: OpenAI is named and refused until a DPIA; contract 0.3.0 without the Xano change is a recorded exception; worker concurrency 1, timeout 900s, dispatch deadline 960s, lease 1200s. Tasks now keep Rekognition off the pass-through moderator, add a queue-pause runbook task, a Kyle red-team checkpoint, if/then contract tests, and bind `roles/run.invoker` only after the worker exists.
- Gateway: `POST /v1/batches` (HMAC, kill switch, per-job rejects, named tasks, 1 MiB spill). FastAPI version 0.3.0. Terraform for the job bucket, queue, worker and empty `gateway-to-xano-hmac` secret is written and validated. Not applied. Not committed.

## Decisions
- Cursor kept Vertex as the only live generator. `model_settings.provider` `openai` will end `error_terminal` `VALIDATION_FAILED` in US2. No OpenAI call.
- Cursor added the missing `error_terminal` if/then so it requires `CallbackError`, matching the existing callback description. Status meanings are unchanged.
- Hosts that are not known yet (callback URL, Xano file host, CloudFront domain) are empty in tfvars. The app does not invent them.

## Open questions / blockers
- Kyle re-applies GCP bootstrap in both projects before the first 005 deploy. Agents did not apply it.
- Kyle sets `callback_url`, `xano_file_host` and `cloudfront_domain` in the dev and prod tfvars before that deploy, and sets the `gateway-to-xano-hmac` secret value.

## Next
- US2 (claim, generate, store, callback). Do not start a paid eval. Do not apply Terraform from an agent session.
