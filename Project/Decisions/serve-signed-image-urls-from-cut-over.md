---
type: decision
title: "serve-signed-image-urls-from-cut-over"
project: tomale-rn-v1
status: accepted
date: "2026-11-27"
related:
  - "[[2026-11-27-001]]"
  - "[[pr-b-contract-review]]"
  - "[[sign-image-urls-with-a-lambda-signer-behind-cloudfront]]"
  - "[[migrate-image-storage-to-aws-s3-signed-urls]]"
affects:
  - "[[PRD-Image-Pipeline]]"
  - "[[security-model]]"
  - "tomale-rn-test image display (refresh expired links)"
  - "Xano image reads (S3 key → signed URL)"
features:
  - F-story-generation
  - F-characters
  - F-bookshelf
  - X-security
---

# Decision: serve-signed-image-urls-from-cut-over

## What we decided

Kyle, 27/11 (D2 (a) in [[pr-b-contract-review]]): from the image pipeline cut-over, new images live only in private S3, Xano stores the key, and reads return 1-hour CloudFront signed URLs. Reads handle both cases (S3 key present → sign it; otherwise the existing native URL) until M9 migrates the older images. The app refreshes links when they expire, which is an rn-test change.

## Why

Signed URLs are a launch requirement either way ([[pre-launch-checklist]]); doing it at cut-over means it's done once rather than through an interim copy.

## Alternatives considered

(b) Interim copy: Xano copies each finished image into its own storage as today, so no app change, with private S3 following in M9 and children's images staying public until then.

## Trade-offs accepted

A small app change (Cursor) beside 011–013, plus Session A work in Xano for the dual read.

## Workflow detail

Xano reads sign S3 keys and fall back to native URLs until the M9 migration. The app must refresh expired image links (repo-sync item). Applied to the gateway contract on PR #2 (`1519182`).

## Related notes

[[2026-11-27-001]], [[pr-b-contract-review]], [[sign-image-urls-with-a-lambda-signer-behind-cloudfront]], [[migrate-image-storage-to-aws-s3-signed-urls]], [[pre-launch-checklist]], [[PRD-Image-Pipeline]], [[security-model]]
