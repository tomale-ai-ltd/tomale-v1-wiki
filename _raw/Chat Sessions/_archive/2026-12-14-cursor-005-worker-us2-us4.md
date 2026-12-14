---
date: 2026-12-14
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Worker, moderation, dev sink, and polish

## What changed
- US2–US4 and polish T015–T040: worker claim, reference allowlist, Vertex `personGeneration` `ALLOW_ALL`, OpenAI refused, private S3 put, signed callback, three moderation layers, cap of 4, dev callback sink, smoke script, 20 red-team prompts, alerts, ADR 012, threat model, README handover, queue-pause runbook. Not applied. No live provider calls. Not committed.
- Tests: 292 passed. `ruff check` clean. Terraform validate succeeded for dev and prod.

## Decisions
- Cursor kept OpenAI named and uncalled. A job with `provider: openai` ends `error_terminal` / `VALIDATION_FAILED`.
- Queue lag alert uses Cloud Tasks `queue/task_attempt_delays` p99 over 10 minutes. Cloud Monitoring has no oldest-task-age gauge.
- Prices stay in `eval/pricing.yaml`. The worker reads them through `eval.cost`.

## Open questions / blockers
- Kyle applies GCP bootstrap in both projects, fills `callback_url`, `xano_file_host`, and `cloudfront_domain`, and adds the `gateway-to-xano-hmac` secret version. Commands are in the chat, not run here.
- T041 stays Kyle's: run the red-team set in dev after deploy and attach the results.

## Next
- Commit and open the PR when Kyle asks. Do not apply Terraform from an agent session.
