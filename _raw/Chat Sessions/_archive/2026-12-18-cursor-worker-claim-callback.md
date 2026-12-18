---
date: 2026-12-18
source: cursor
branch: fix/rate-limit-claim
feature: 005-batches-worker-moderation
---

# Worker: release a rate-limited claim and log callback failures

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/38 commit `3cbe56a`. GitHub `test` passed in 1m26s (run 50341610874).
- A transient provider 503 shortens the ledger claim (generation-match) so the next queue retry can take it after 1 second, or after a numeric Retry-After, capped at the 1200 s lease.
- Production callback tries sleep 1, 2, 4, 8 s. `callback_failed` logs the last HTTP status and JSON `code` / `message`. A finished-entry re-send logs `callback_resend`.

## Decisions
- Cursor expired the claim by moving `claimed_at` back, instead of deleting it, so a retry inside the short window still backs off. A lost generation match leaves the original claim.
- AWS 503s still hold the claim. Kyle's request was the provider rate-limit path.
- No terraform, gcloud, or deploy.

## Open questions / blockers
- None.

## Next
- Kyle reviews and merges, then deploys. No apply was run.
