---
date: 2026-12-12
source: cursor
branch: fix/deploy-write-actions
feature: 004-feature-004-aws
---

# github-deploy write audit

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/25, commit `90c43d0`. Dev apply failed on `cloudfront:AllowVendedLogDeliveryForResource` while creating the delivery source. The audit against the AWS service authorization reference and the CloudWatch vended-logs user-permission docs added that action on `distribution/*`, `logs:UpdateDeliveryConfiguration` on the delivery resources, and `logs:DescribeConfigurationTemplates` on `*`. The other create, update, and delete actions for the env stack were already on `github-deploy`.

## Decisions
- Cursor did not grant `s3:DeleteObject` on real image keys. Bucket `force_destroy` is false.
- The Firehose log-delivery service-linked role is not added. The destination is S3.

## Open questions / blockers
- The live role stays on the previous policy until Kyle re-applies bootstrap.

## Next
- Kyle re-applies bootstrap once in both workspaces from this branch, then re-runs the dev AWS apply. Dev: `cd infra/aws/bootstrap`, `AWS_PROFILE=tomale-dev`, `terraform workspace select dev`, `terraform plan -var-file=dev.tfvars`, `terraform apply -var-file=dev.tfvars`. Prod: `AWS_PROFILE=tomale-prod`, workspace `prod`, `-var-file=prod.tfvars`.
