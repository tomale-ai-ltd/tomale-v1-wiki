---
type: decision
title: "store-all-user-files-privately-with-signed-links"
project: tomale-rn-v1
status: accepted
date: "2026-12-10"
related:
  - "[[2026-12-08-claude-012-scope]]"
  - "[[migrate-image-storage-to-aws-s3-signed-urls]]"
  - "[[sign-image-urls-with-a-lambda-signer-behind-cloudfront]]"
  - "[[serve-signed-image-urls-from-cut-over]]"
  - "[[use-no-service-account-keys-on-gcp]]"
affects:
  - "[[PRD-Image-Pipeline]]"
  - "[[image-pipeline-future-state]]"
  - "[[security-model]]"
  - "[[backend-xano]]"
  - "[[pre-launch-checklist]]"
  - "[[PRD-Store-Orders]]"
  - "Xano: gateway/tts, image executors, docgen_papermill_generate_pdf_*, print_on_demand/hpbc_create_order, upload endpoints"
  - "tomale-image-gateway (S3 writes for audio)"
features:
  - X-security
  - F-bookshelf
  - F-story-generation
  - F-characters
  - F-store
---

# Decision: store-all-user-files-privately-with-signed-links

## What we decided

Kyle, 10/12, during 012 ("essentially all user generated data"), widening [[migrate-image-storage-to-aws-s3-signed-urls]] and [[sign-image-urls-with-a-lambda-signer-behind-cloudfront]] from images to every user file:

1. **Every file a family creates, or that Tomale makes for them, is stored privately** in the image pipeline's S3 bucket (eu-west-2, Block Public Access, encrypted at rest) and is only reachable through a CloudFront signed link that expires. Xano stores the S3 key, never a public URL. That covers:
   - generated story cover and page pictures and character pictures (already decided);
   - **page narration** (MP3), under an `audio/` prefix;
   - **print PDFs** (cover and inner for orders, and any story PDF);
   - **parent uploads** (character photos, story attachments and covers, profile images).
   Database content (story text, conversations, reading progress) is not affected.
2. **Links:** one hour for anything the app shows or plays. **Print PDFs** get a link valid for several days, created at the moment the order is submitted to the print provider (HPBC fetches by URL and may fetch again on a retry or reprint); no long-lived link is stored.
3. **Who writes to S3:** the gateway writes what it makes (pictures, and narration from the cut-over: it saves the MP3 itself and returns the key, so Xano no longer handles the audio bytes) using its existing STS web-identity access. Everything else (PDFs, parent uploads) is written by Xano through **one-off presigned upload links issued by the Lambda signer**, so Xano never holds AWS keys.
4. **Timing:** new pictures and narration move at the image pipeline cut-over (MI); new PDFs and uploads at the cut-over or with M9; existing files in the M9 migration. Until then reads accept both an S3 key (sign it) and the old native URL.
5. **The app treats every file link as short-lived** (already the rule in `tomale-api.mdc`, RS-2026-12-01-01, and built into 012 for images and audio): never cache past expiry, refetch the owning record when a link fails.

## Why

Narration is a child's personalised story read aloud, and print PDFs and parent photos are as personal as the pictures. Today all of them sit in Xano's public storage, where anyone with a link can open them indefinitely. One storage rule for every user file is simpler to explain in the privacy notice and the account-closing purge than a mix.

## Alternatives considered

- Keep narration, PDFs and uploads in Xano's public storage and move only images: rejected (personal data reachable by link forever).
- Xano private files: Xano would have to sign URLs itself and the files would stay split from the images; rejected for one signer and one bucket.
- Give Xano AWS keys to write to S3: rejected ([[use-no-service-account-keys-on-gcp]]; no stored cloud keys anywhere).

## Trade-offs accepted

- More work at the cut-over (an `audio/` path in the gateway, presigned uploads in the signer, PDF link creation at order submission) and in M9 (moving existing files).
- Every read that returns files calls the signer; the cost is one call per story or character, not per file.
- A print link valid for days is a longer exposure window; it is created only at submission, for one order, and never stored.

## Workflow detail

Build items belong to the image pipeline plan (MI) and M9, not to 012; 012 only needs the short-lived-link rule in the app, which it has. Pending updates proposed 10/12: PU-2026-12-10-01 ([[PRD-Image-Pipeline]] and [[image-pipeline-future-state]]) and PU-2026-12-10-02 ([[pre-launch-checklist]], [[security-model]]). Same day: the old prototype `ai_pipeline/create_tts_audio` was deleted; its Google service account `tomale-xano-file-upload` (project tomale-operations) has its key revoked and is disabled, and env `google_serviceAccountKey` is removed from Xano.

## Related notes

migrate-image-storage-to-aws-s3-signed-urls, sign-image-urls-with-a-lambda-signer-behind-cloudfront, serve-signed-image-urls-from-cut-over, use-no-service-account-keys-on-gcp, 2026-12-08-claude-012-scope
