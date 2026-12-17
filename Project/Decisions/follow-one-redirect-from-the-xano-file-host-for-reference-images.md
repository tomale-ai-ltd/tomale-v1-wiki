---
type: decision
title: follow-one-redirect-from-the-xano-file-host-for-reference-images
project: tomale-rn-v1
status: accepted
date: 2026-12-16
related:
  - "[[2026-12-16-001]]"
  - "[[2026-12-13-001]]"
  - "[[move-character-pictures-to-the-gateway-before-launch]]"
affects:
  - tomale-image-gateway 005 spec and plan (reference fetch rule)
  - image-worker env var XANO_STORAGE_REDIRECT_PREFIX
features:
  - F-story-generation
  - X-security
---

# Decision: follow-one-redirect-from-the-xano-file-host-for-reference-images

## What we decided

Kyle, 16/12 (approved the fix on gateway PR #33): when the image worker fetches a reference image from the Xano file host (`api.tomale.ai`), it follows **one** redirect, and only to an HTTPS address under `XANO_STORAGE_REDIRECT_PREFIX` (the Xano storage bucket). A second hop, another bucket, another host or plain HTTP is refused. CloudFront references still follow no redirects.

This relaxes the "no redirects" part of the 005 reference-fetch rule recorded on 13/12 ([[2026-12-13-001]]). The rest of that rule stands.

## Why

Not discussed in session notes.

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

The worker accepts one fixed extra destination. Logs keep the host and path only. [[move-character-pictures-to-the-gateway-before-launch]] notes that moving character pictures to the gateway retires this allowance for new characters.

## Workflow detail

The first apply is config only: the env var is set in the dev and prod tfvars and creates a new Cloud Run revision, not a new resource. Kyle applies dev before re-running the smoke.

## Related notes

- [[2026-12-16-001]]
- [[2026-12-13-001]]
- [[move-character-pictures-to-the-gateway-before-launch]]
