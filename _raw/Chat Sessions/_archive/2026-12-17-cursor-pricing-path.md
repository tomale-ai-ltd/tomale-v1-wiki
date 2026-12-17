---
date: 2026-12-17
source: cursor
branch: fix/pricing-path
feature: 005-feature-005-image-pipeline
---

# Worker callback crashed because pricing.yaml was not in the image

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/34 on `fix/pricing-path`. Commits `7bdc8be` and `04b410a`. GitHub `test` passed on the second run.
- `eval/pricing.yaml` stays the checkout copy. The wheel force-includes it beside the eval module. The image build copies that file in so `uv sync` can see it. Outside a checkout, `load_pricing()` reads the packaged file.
- The 16 Dec log export was 26 slow HTTP 500s (two bursts of 13) and 91 fast HTTP 503s. One Error Reporting group. The 503s are retries, not a second exception.

## Decisions
- Cursor kept Google's Option A (package the file) and did not add a Cloud Run env var. A default of `/app/eval/pricing.yaml` would still miss the file.
- Kyle asked to commit, push, and open the PR so he can rebase and merge. Cursor did not merge.

## Open questions / blockers
- The running revision `image-worker-00006-jw7` still 500s until this image is deployed.

## Next
- Kyle rebases and merges, then deploys dev and re-runs a smoke.
