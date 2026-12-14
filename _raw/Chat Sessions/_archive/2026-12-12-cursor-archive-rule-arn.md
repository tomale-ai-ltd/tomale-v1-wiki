---
date: 2026-12-12
source: cursor
branch: fix/archive-rule-analyzer-arn
feature: 004-feature-004-aws
---

# Archive rule CLI needs the analyzer ARN

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/26, commit `e421da6`. Dev smoke is green. The archive step failed because `apply-archive-rule` requires `--analyzer-arn`. `deploy-dev.yaml` and `promote-prod.yaml` now build `arn:aws:access-analyzer:eu-west-2:<account>:analyzer/account` from `aws sts get-caller-identity` and pass it for both rules. No bootstrap change. actionlint 1.7.7 passed locally.

## Decisions
- Cursor took the account id from the assumed deploy role rather than adding a Terraform output.

## Open questions / blockers
- The live dev deploy still has the old command until this merges and the job is re-run.

## Next
- Merge and re-run the dev deploy so the archive step can finish.
