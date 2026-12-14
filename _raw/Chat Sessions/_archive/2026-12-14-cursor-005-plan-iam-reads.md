---
date: 2026-12-14
source: cursor
branch: fix/005-dev-apply
feature: 005-batches-worker-moderation
---

# Plan IAM reads for the env stacks

## What changed
- Custom role `envStackIamReads` on github-plan and github-deploy: `cloudtasks.queues.getIamPolicy`, `run.services.getIamPolicy`, `iam.serviceAccounts.getIamPolicy`, `secretmanager.secrets.getIamPolicy`, `resourcemanager.projects.getIamPolicy`. No setIamPolicy. Job-bucket `storage.buckets.getIamPolicy` stays on the conditional bucket roles.
- Pushed to https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/29. Not applied.

## Decisions
- One role covers every env-stack IAM binding, not only the queue that 403'd. `roles/viewer` already lists the non-Cloud-Tasks reads; Cloud Tasks viewer does not include `queues.getIamPolicy`.
- Deploy already has get and set for queue, Cloud Run, service accounts, and secrets through the admin roles. The shared read role covers project getIamPolicy without relying on the conditional projectIamAdmin binding.

## Open questions / blockers
- Kyle re-applies bootstrap in both projects, then re-runs the dev plan. The plan check stays red until that apply, because CI still uses the old plan role.

## Next
- Do not apply from this session.
