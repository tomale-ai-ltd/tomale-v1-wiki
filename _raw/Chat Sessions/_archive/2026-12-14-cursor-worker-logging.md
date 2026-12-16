---
date: 2026-12-14
source: cursor
branch: fix/worker-logging
feature: 005-batches-worker-moderation
---

# Worker logs were dropped

## What changed
- `worker/__main__.py` calls `configure_logging` before uvicorn, the same helper the gateway uses. `log_event` now reaches stdout as JSON.
- `handle_task` logs `claim_backoff` with `claimed_at` when a fresh claim returns 503.
- Commit `71879f3` on `fix/worker-logging`. Not merged.

## Decisions
- Cursor logged `image_jobs_id` and `attempt` on the backoff event as well as `claimed_at`. A lost create-if-absent race has no entry, so `claimed_at` is null.

## Open questions / blockers
- Kyle has more findings from the first-attempt smoke logs. Do not merge this PR until those are in.

## Next
- Confirm the GitHub `test` check, then wait for the next smoke findings.
