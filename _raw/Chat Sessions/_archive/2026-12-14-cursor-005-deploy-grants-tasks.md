---
date: 2026-12-14
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Constrain deploy IAM grants and write 005 tasks

## What changed
- `infra/bootstrap/main.tf`: `roles/resourcemanager.projectIamAdmin` is now conditional (`modifiedGrantsByRole` hasOnly the six env-stack roles). Added `roles/logging.configWriter` for github-deploy, `roles/logging.viewer` for github-plan, and `logging.googleapis.com`.
- `tests/unit/test_deploy_grant_condition.py` locks that list. Plan and README updated. `specs/005-batches-worker-moderation/tasks.md` written (T001–T039). Not committed.

## Decisions
- Kyle asked for the condition and for log-metric / alert permissions before tasks. Docs: condition expression is `api.getAttribute('iam.googleapis.com/modifiedGrantsByRole', []).hasOnly([...])`, max 10 roles, no role that can grant IAM.
- 003 binds `roles/secretmanager.secretAccessor`. 005 binds that plus `aiplatform.user`, `cloudtasks.enqueuer`, `storage.objectAdmin`, `iam.serviceAccountUser`, `run.invoker`.
- `roles/monitoring.editor` already includes `monitoring.alertPolicies.create`. It does not include `logging.logMetrics.create`, so `logging.configWriter` was added.

## Open questions / blockers
- Kyle re-applies GCP bootstrap in both workspaces before the first 005 deploy. Cloud Tasks admin, bucket-create permissions, and the Cloud Tasks and Vertex APIs are still tasks (T004–T005), not applied.

## Next
- `/speckit.implement` when Kyle asks. Tasks are T001–T039.
