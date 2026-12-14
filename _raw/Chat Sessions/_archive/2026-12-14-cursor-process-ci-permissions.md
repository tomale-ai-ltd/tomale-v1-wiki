---
date: 2026-12-14
source: cursor
branch: process/ci-and-permissions
feature: process-ci-permissions
---

# CI start check, first-apply list, and IAM matrix

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/30 (`07359b8`). No Terraform behaviour change.
- The test job builds the image and starts the gateway and the worker with no secrets. Gateway `GET /v1/health` is 200, a work route is 401, worker `POST /` is 503, each within 30 seconds.
- `infra/FIRST-APPLY-CHECKLIST.md` answers (a)–(e) for the 005 resources. CI requires that section on any PR that touches `infra/`.
- `infra/PERMISSIONS.md` lists current grants for the eight identities and planned `s3:GetObject` on `portraits/*` (IP-18) and `s3:PutObject` on `shadow/*` (IP-11). `tests/unit/test_permissions_matrix.py` fails if the `now` rows differ from Terraform. `/speckit.plan` updates the matrix before tasks.

## Decisions
- Cursor left gateway work routes at 401 when the HMAC secret is unset. The worker stays 503. This PR does not change that.
- The worker still calls AWS before it listens. CI stands up a local token endpoint and STS so that call returns. No cloud credential and no secret value.
- Deploy keeps the existing predefined admin roles, including the ones that can set IAM or read a secret value. The narrow grants (conditional project IAM admin, job-bucket prefix, secret accessor, AWS secret denies) stay as they are.

## Open questions / blockers
- None for this PR. It is not merged.

## Next
- Kyle reviews and merges. Later 005 infra changes fill the first-apply section and update the matrix first.
