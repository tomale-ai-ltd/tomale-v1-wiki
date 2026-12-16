---
date: 2026-12-14
source: cursor
branch: fix/worker-logging
feature: 005-batches-worker-moderation
---

# Sink 401 and reference host did not resolve

## What changed
- Commit `91ae8d3` on PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/32, with the logging fix still on the branch. Not merged.
- The dev callback sink loads `gateway-to-xano-hmac` from `CALLBACK_HMAC_SECRET_RESOURCE` when the env secret is empty.
- The worker uses `default_resolver` (DNS) for reference hosts. Ledger `179727410667701-1` was `error_terminal` / `VALIDATION_FAILED` / `reference host did not resolve` because an unset resolver always refused the fetch, so no image was stored.

## Decisions
- Cursor kept the env secret as the override when it is set, and caches a successful Secret Manager read on the app for later callbacks.

## Open questions / blockers
- Kyle said more findings may follow. Do not merge yet.

## Next
- Confirm the GitHub `test` check, then wait for the next smoke finding.
