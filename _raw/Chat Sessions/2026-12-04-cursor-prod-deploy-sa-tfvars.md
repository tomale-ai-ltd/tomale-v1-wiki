---
date: 2026-12-04
source: cursor
branch: chore/prod-deploy-sa-reader-tfvars
feature: prod-deploy-sa-reader
---

# Uncomment prod_deploy_sa_email in dev bootstrap example

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/21 — CI green.
- `infra/bootstrap/tfvars/dev.bootstrap.tfvars.example`: set `prod_deploy_sa_email` for promote reader grant.

## Decisions
- None beyond Kyle's ask.

## Open questions / blockers
- Kyle still needs to apply the updated **dev** bootstrap tfvars for the IAM grant to take effect.

## Next
- Merge PR #21; re-apply dev bootstrap with the example (or matching local) tfvars.
