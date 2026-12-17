---
date: 2026-12-17
source: claude
feature: 005 batches, worker, moderation and callbacks — first clean book in dev
---

# 005: first clean golden book in dev (17/12)

Golden G01 ("Postman Pip"), 13 jobs, dev, gateway main after PR #34: **13/13 complete, 79.3 s wall clock, estimated $1.31, 13 generations** (no regenerations), smoke upload cleaned up. Images private in `s3://tomale-images-dev/images/stories/648/`. Federation Cloud Run → AWS writer role works live.

## Bugs found on the way (14–17/12)
- Worker never configured logging (PR #32); dev sink never loaded its HMAC (#32); worker reference resolver unset (#32).
- Xano `/vault/` links redirect to `storage.googleapis.com/xpbq-4o0r-3vrp.e2.xano.io/`; one redirect allowed to that prefix only ([[follow-one-redirect-from-the-xano-file-host-for-reference-images]], PR #33).
- `eval/pricing.yaml` not in the image (PR #34).
- Smoke script made real (golden inputs, Pip's signed portrait, unique ids, preflight, cleanup).
- Process: CI container-start test, first-apply checklist, `infra/PERMISSIONS.md` matrix (#30).

## Still open for 005
- [ ] Lazy STS **and credential refresh**: the worker assumes the writer role once at startup with static credentials, which expire (≤1 h), so S3/Rekognition fail later. Must land before prod use and Session A.
- [ ] Container test also exercises packaged-file reads.
- [ ] T041 red-team run in dev (Kyle), results on the PR.
- [ ] Kyle's visual check of the book (consistency, style, stray text, limbs).
- [ ] Promote to prod; set prod `gateway-to-xano-hmac`; confirm the two prod SNS emails (prod subscriptions expired unconfirmed).
- [ ] Follow-ups: style samples to S3 `images/styles/`; reproducible signer zip; Node 24 action versions; pin setup-uv.
