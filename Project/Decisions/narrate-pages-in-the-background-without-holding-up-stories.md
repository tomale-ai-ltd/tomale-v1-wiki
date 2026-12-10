---
type: decision
title: "narrate-pages-in-the-background-without-holding-up-stories"
project: tomale-rn-v1
status: accepted
date: "2026-12-08"
related:
  - "[[2026-12-08-002]]"
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[012-xano-prompts]]"
affects:
  - "[[PRD-E-Reader]]"
  - "[[story-creation-flow]]"
  - "Xano: image_jobs (job type page-audio), executor_page_audio, image_worker_tick, orchestrator_story_images"
features:
  - F-bookshelf
  - F-story-generation
---

# Decision: narrate-pages-in-the-background-without-holding-up-stories

## What we decided

Kyle, 08/12: read-to-me is in 012 and never holds up a story. Page-audio jobs run on the existing job queue (`image_jobs`, new job type `page-audio`), the completion check is unchanged, and the reader plays pages silently until their audio exists.

## Why

The gateway's `/v1/tts` is live and quick; gating completion on audio would reopen 011's completion logic.

## Alternatives considered

Make narration part of completion (PRD-E-Reader §5a "ready by the time the story is"); rejected.

## Trade-offs accepted

In an outage a story can be Done with some pages unnarrated; the backfill function (`admin/backfill_page_audio`, R9) covers it.

## Workflow detail

The reader shows read-to-me greyed out with "Tomale's voice is still getting ready" for a page without audio and carries on silently ([[012-bookshelf-reader-micro-prd]]). R4 published 09/12; Postman folder 2 made story 748 with audio on all 12 pages.

## Related notes

- [[2026-12-08-002]], [[2026-12-09-001]]
- [[read-stories-aloud-with-google-tts-through-the-gateway]]
