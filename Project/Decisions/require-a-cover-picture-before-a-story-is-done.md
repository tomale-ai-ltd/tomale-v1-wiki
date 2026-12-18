---
type: decision
title: require-a-cover-picture-before-a-story-is-done
project: tomale-rn-v1
status: accepted
date: 2026-12-18
related:
  - "[[2026-12-18-001]]"
  - "[[session-a-xano-brief]]"
  - "[[merge-session-a-and-cut-over-and-drop-the-image-migration]]"
  - "[[formalise-story-status-lifecycle]]"
affects:
  - "[[story-creation-flow]]"
  - "[[image-generation-flow]]"
  - "[[pre-launch-checklist]]"
  - ai_pipeline/story_completion_check
features:
  - F-story-generation
---

# Decision: require-a-cover-picture-before-a-story-is-done

## What we decided

Kyle, 18/12 (Session A step A8, option A): a story only becomes Done when it also has a cover picture. `story_completion_check` requires a cover (`cover_image` or `cover_image_s3_key`) as well as no page images remaining and a moderation result of Pass or Parental Approval.

## Why

The image gateway sends the whole book at once and no longer guarantees that the cover lands first. Without the check, a story could be marked Done with no cover.

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

A cover that ends `error_terminal` leaves the story In Queue, the same as a failed page. Before launch that needs a failed state, a parent alert and possibly a refund (open point in [[2026-12-18-001]]).

## Workflow detail

One-line change to `ai_pipeline/story_completion_check`, published in Session A step A8. The same step counts S3 keys as images in the `images_remaining` recount, so a story that mixes gateway and OpenAI pages still completes.

## Related notes

[[2026-12-18-001]] · [[session-a-xano-brief]] · [[story-creation-flow]] · [[merge-session-a-and-cut-over-and-drop-the-image-migration]]
