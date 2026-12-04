---
date: 2026-12-04
source: cursor
branch: fix/uptime-host-ci
feature: uptime-check-host
---

# Pass Cloud Run host into uptime check

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/20 — CI green (`test`, `terraform (dev)`, `terraform (prod)`). Supersedes closed #19 (Actions delayed starting).
- `modules/monitoring`: `uptime_host` var; removed `REPLACE_AFTER_DEPLOY` + `ignore_changes`.
- Both envs: `uptime_host = trimprefix(module.cloud_run.uri, "https://")`.
- Confirmed `uptime_url` labels are `project_id` + `host` (Cloud Monitoring API resources + provider docs).

## Decisions
- Cursor: labels already correct; only the host value was wrong.

## Open questions / blockers
- None.

## Next
- Kyle: merge PR #20; re-run deploy-dev so the uptime check is created.
