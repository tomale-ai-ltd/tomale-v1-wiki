---
date: 2026-12-14
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Dev apply: alert filters and worker startup

## What changed
- Worker 5xx alert now uses `run.googleapis.com/request_count` on `cloud_run_revision` with `response_code_class=5xx`. Callback and Vertex 429 alerts stay log-based, on `cloud_run_revision` rather than `global`. A 60s `time_sleep` waits for the metric descriptor.
- The worker log is `NotFound` on `gateway-to-xano-hmac` with no version. Startup no longer exits. The process listens, logs that the secret has no version, and returns 503 before a provider call. The container command is the venv Python with empty args, and the worker env includes `GCP_PROJECT_ID`.
- Tests: 296 passed. Terraform validate succeeded for dev and prod. Pull request https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/29 against main. Not merged.

## Decisions
- A Vertex quota metric is counted on a different monitored resource, so the 429 alert stays the worker's `provider_rate_limited` log metric.
- A missing secret version is the same case as the gateway HMAC: start, fail closed, and try again on the next task.

## Open questions / blockers
- Kyle re-applies dev after this is on the branch. The secret commands are unchanged. The revision can become ready before the version exists.

## Next
- Re-apply dev after this merges. Do not apply from this session.
