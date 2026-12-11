---
date: 2026-12-11
source: cursor
branch: fix/deploy-readonly-denies
feature: 004-feature-004-aws
---

# github-deploy ReadOnlyAccess with object denies

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/24, commit `c7c9119`. Bootstrap attaches `ReadOnlyAccess` to `github-deploy`. Inline denies still block `GetSecretValue` on `cloudfront-url-signing-key`, and `GetObject` plus `GetObjectVersion` on every object except the state bucket and `images/_smoke/*`. Log objects fall under that deny. Scoped writes and the stack-role managed-policy deny stay. ADR 011 records it.

## Decisions
- Cursor included `s3:GetObjectVersion` because the image bucket is versioned and `ReadOnlyAccess` grants that action. The smoke prefix and the state bucket are the only object-read exceptions.

## Open questions / blockers
- Dev AWS apply stays failed until Kyle re-applies bootstrap.

## Next
- Kyle re-applies bootstrap in both workspaces. Dev: `cd infra/aws/bootstrap`, `AWS_PROFILE=tomale-dev`, `terraform workspace select dev`, `terraform plan -var-file=dev.tfvars`, `terraform apply -var-file=dev.tfvars`. Prod: `AWS_PROFILE=tomale-prod`, workspace `prod`, `-var-file=prod.tfvars`. Then re-run the dev AWS apply.
