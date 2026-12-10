---
type: decision
title: "store-reading-progress-on-the-server-per-profile"
project: tomale-rn-v1
status: accepted
date: "2026-12-08"
related:
  - "[[2026-12-08-002]]"
  - "[[2026-12-10-001]]"
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[012-xano-prompts]]"
  - "[[account-closing-micro-prd]]"
affects:
  - "[[PRD-E-Reader]]"
  - "[[v2-backlog]]"
  - "[[v1-feature-map]]"
  - "[[roadmap]]"
  - "[[pre-launch-checklist]]"
  - "[[security-model]]"
  - "[[account-closing-micro-prd]]"
  - "Xano: reading_progress"
features:
  - F-bookshelf
  - X-security
---

# Decision: store-reading-progress-on-the-server-per-profile

## What we decided

Kyle, 08/12: reading progress is stored on the server, per profile, with an estimated reading time (new table `reading_progress`: last page, first-finished time, times finished, seconds read). Reading time is foreground time in the reader, paused after 2 minutes idle, capped at 10 minutes per report. This reverses the V2 backlog line "Server-side reading progress and stats (`reading_logs`)" and PRD-E-Reader's "progress on the device".

## Why

The same child moves between family devices, and reading time is a useful product metric.

## Alternatives considered

Device only (as specced): no backend, no metrics.

## Trade-offs accepted

- About a day of backend and Postman work.
- Reading time per child profile is behavioural data about a child, so it must be named in the privacy notice, kept minimal (no per-page timings), not shown in the app for now, and deleted by the M7 purge.
- Accepted 10/12: two simultaneous first reading reports can make the second fail on the unique index; no data harm.

## Workflow detail

R1 schema applied 09/12; R5–R7 published 10/12 (`reading` on the list and detail; `POST /instant_stories/{id}/reading` with inputs `page` and `seconds`). The app keeps a local copy for offline use ([[012-bookshelf-reader-micro-prd]]).

## Related notes

- [[2026-12-08-002]], [[2026-12-09-001]], [[2026-12-10-001]]
