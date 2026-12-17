---
type: decision
title: merge-session-a-and-cut-over-and-drop-the-image-migration
project: tomale-rn-v1
status: accepted
date: 2026-12-17
related:
  - "[[session-a-xano-brief]]"
  - "[[IP-10-xano-session-a]]"
  - "[[IP-11-shadow-mode]]"
  - "[[IP-16-xano-session-b-cut-over]]"
  - "[[serve-signed-image-urls-from-cut-over]]"
affects:
  - "[[image-pipeline-plan]]"
  - "[[roadmap]]"
  - "[[PRD-Image-Pipeline]]"
  - "[[CURRENT]]"
features:
  - F-story-generation
  - X-platform
---

# Decision: merge-session-a-and-cut-over-and-drop-the-image-migration

## What we decided

Kyle, 17/12, because there are no live users:
- **Session A includes the cut-over.** Xano Session A builds the gateway path, proves it end to end (A0–A12), then switches it on (A13: gateway page and cover records become the defaults, `image_gateway_enabled` "true"). There is no separate Session B; IP-16 keeps only the launch gate G2 (load test, chaos tests, security review, printed proof, rollback drill), run on the live setup before the public launch.
- **No shadow mode (IP-11).** Everyday dev use of the switched-on pipeline replaces it; the Pastel chalk prompt check moves there.
- **No migration of older images (M9).** Existing stories are test data. Chosen stories for test accounts (Postman fixtures and any demo stories Kyle names) are regenerated through the gateway with `test/dispatch_story_to_gateway`, so their pictures move to S3. The dual read (S3 key first, else the native URL) stays, so anything left over still shows.
- Kept: the OpenAI records as the fallback and the kill switch, as a one-step rollback.

## Why

Running the old and new paths side by side, and migrating old images, only protect live users and their data. With none, they cost time and delay the move to credits, private storage and faster books. Cut-over moves from about 12–16/01 to the end of Session A (about 18–22/12), which also lets IP-18 (character pictures) start earlier.

## Alternatives considered

- Keep Session A switched off, shadow mode, then a Session B cut-over in January (the previous plan): rejected; it protects nobody now.
- Migrate every older image to S3 (M9): rejected; test data. Only chosen test-account stories are regenerated.

## Trade-offs accepted

Problems are found in daily dev use rather than in a shadow comparison. The G2 checks still gate the public launch.
