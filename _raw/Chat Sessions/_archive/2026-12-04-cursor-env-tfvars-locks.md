---
date: 2026-12-04
source: cursor
branch: fix/env-tfvars-and-provider-locks
feature: deploy-dev-tfvars
---

# Commit env tfvars; pass image via -var; multi-platform provider locks

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/18 — CI green (`test`, `terraform (dev)`, `terraform (prod)`).
- `.gitignore`: `!infra/envs/*/terraform.tfvars`; committed dev/prod tfvars without `image` or `prod_deploy_sa_email`.
- deploy-dev / promote-prod: `-var="image=…"`; terraform-pr placeholder `-var` for plans.
- Provider locks for bootstrap/dev/prod: `linux_amd64` + `darwin_amd64`.

## Decisions
- Cursor: keep bootstrap `*.tfvars` examples ignored; only env `terraform.tfvars` committed.

## Open questions / blockers
- None.

## Next
- Kyle: merge PR #18; re-run deploy-dev.
