---
type: decision
title: "regenerate-borderline-images-then-fail"
project: tomale-rn-v1
status: accepted
date: "2026-11-27"
related:
  - "[[2026-11-27-001]]"
  - "[[pr-b-contract-review]]"
  - "[[moderate-generated-images-in-three-layers]]"
  - "[[moderate-free-text-instructions-with-moderation-text-policy]]"
affects:
  - "[[PRD-Image-Pipeline]]"
  - "tomale-image-gateway contract (`contracts/gateway.openapi.yaml`)"
features:
  - F-story-generation
  - F-characters
  - X-security
---

# Decision: regenerate-borderline-images-then-fail

## What we decided

Kyle, 27/11 (D1 (a) in [[pr-b-contract-review]]): when image moderation says a generated image is borderline ("a parent should look at this"), the gateway regenerates it, and if it's still borderline the job fails. No borderline picture ever reaches a story. The regeneration happens inside the worker within the same attempt; only the final outcome is reported in the callback (note for IP-09). In the contract, `complete` is only allowed with enforcement `none`; any other enforcement ends in `error_terminal` with `MODERATION_BLOCKED`.

## Why

It matches the rule already used for character pictures ([[moderate-free-text-instructions-with-moderation-text-policy]]) and keeps parents' inboxes free of image approvals. Today Tomale moderates only text, so the borderline verdict comes from the new output layers (provider filters, Rekognition, the Tomale-guidelines judge).

## Alternatives considered

(b) Keep the picture and send the story to parental approval, like flagged text.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Applied to the gateway contract on PR #2 (`1519182`). The IP-09 worker brief carries the in-attempt regeneration.

## Related notes

[[2026-11-27-001]], [[pr-b-contract-review]], [[moderate-generated-images-in-three-layers]], [[moderate-free-text-instructions-with-moderation-text-policy]], [[PRD-Image-Pipeline]]
