---
date: 2026-12-03
source: cursor
branch: chore/first-deploy-prep
feature: first-deploy-prep
---

# First-deploy prep: HMAC missing-version, lockfile, dispatch

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/16 — CI green (`test`, `terraform (dev)`, `terraform (prod)`).
- Commits: bootstrap `.terraform.lock.hcl`; HMAC Secret Manager missing-version fail-closed (empty secret, 401, health OK, refresh retry) + unit test; `workflow_dispatch` on `deploy-dev.yaml`; terraform-pr skip remote plan when `default.tfstate` absent (plan SA objectViewer can’t seed empty state) + `token_format: access_token` for GCS probe; `init -lock=false`.

## Decisions
- Cursor: treat SM NotFound / FailedPrecondition (no enabled version) as start-empty rather than crash; log `hmac_secret_missing`.
- Cursor: skip remote TF plan until first apply seeds state (can't grant plan SA write without bootstrap apply).

## Open questions / blockers
- First `deploy-dev` apply still needed to seed `envs/dev` state before PR plans emit a real plan.

## Next
- Kyle: review/merge PR #16; add HMAC secret version; run deploy-dev (push to main or workflow_dispatch).
