---
date: 2026-12-13
source: cursor
branch: fix/promote-prod-setup-uv
feature: 004-feature-004-aws
---

# Prod promote installs uv before the signer zip

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/27, commit `13e3f6e`. `promote-prod.yaml` installs uv with `astral-sh/setup-uv@v6` before `Build signer zip`, gated on `AWS_DEPLOY_ROLE_PROD` and `AWS_STATE_BUCKET_PROD`. That matches the step `deploy-dev.yaml` already has. actionlint 1.7.7 passed locally.

## Decisions
- Cursor copied the `@v6` ref deploy-dev uses. No SHA pin was added.

## Open questions / blockers
- None. The step is unused until the next prod promote.

## Next
- Merge before the next prod promote so the signer zip can run.
