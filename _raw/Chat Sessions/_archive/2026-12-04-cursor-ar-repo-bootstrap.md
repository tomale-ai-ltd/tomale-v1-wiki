---
date: 2026-12-04
source: cursor
branch: fix/ar-repo-in-bootstrap
feature: first-deploy-ar-bootstrap
---

# Artifact Registry moved into bootstrap before deploy push

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/17 — CI green (`test`, `terraform (dev)`, `terraform (prod)`).
- `image-gateway` Docker AR repo created in `infra/bootstrap`; removed from `envs/dev` and `envs/prod` (reference by name).
- Optional `prod_deploy_sa_email` on dev bootstrap tfvars for promote reader grant.
- `deploy-dev` docker build: `--platform=linux/amd64 --provenance=false --sbom=false`.
- `infra/README.md` updated.

## Decisions
- Cursor: keep `modules/artifact_registry` and call it from bootstrap (no inline duplicate).
- No deploy-order change, no `-target`. Envs had no state yet so no state move.

## Open questions / blockers
- Kyle must re-apply **dev** bootstrap before re-running deploy-dev.

## Next
- Kyle: merge PR #17; re-apply bootstrap (dev); workflow_dispatch or merge-driven deploy-dev.
