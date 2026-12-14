---
date: 2026-12-12
source: cursor
branch: fix/deploy-readonly-denies
feature: 004-feature-004-aws
---

# Rebase deploy ReadOnlyAccess onto the development subject

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/24 is rebased onto main after PR 23. Commit `7fc137c`. `infra/aws/bootstrap/dev.tfvars` `deploy_subject` is `environment:development`.
- Dev AWS apply on main failed before any create: `github-deploy` cannot `cloudfront:ListCachePolicies`, `cloudfront:ListResponseHeadersPolicies`, or `secretsmanager:GetResourcePolicy`. Those reads are what the `ReadOnlyAccess` attachment on this branch is for. Bootstrap has not been re-applied with that attachment.

## Decisions
- Cursor rebased and force-with-lease pushed the existing branch. No policy change in this step.

## Open questions / blockers
- The live dev role stays on the old policy until Kyle re-applies bootstrap from this branch.

## Next
- Kyle re-applies bootstrap in both workspaces from `7fc137c`, then re-runs the dev AWS apply. Dev: `cd infra/aws/bootstrap`, `AWS_PROFILE=tomale-dev`, `terraform workspace select dev`, `terraform plan -var-file=dev.tfvars`, `terraform apply -var-file=dev.tfvars`. Prod: `AWS_PROFILE=tomale-prod`, workspace `prod`, `-var-file=prod.tfvars`.
