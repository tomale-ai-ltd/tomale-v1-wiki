---
type: decision
title: "let-only-parents-delete-finished-stories"
project: tomale-rn-v1
status: accepted
date: "2026-12-08"
related:
  - "[[2026-12-08-002]]"
  - "[[2026-12-10-001]]"
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[012-xano-prompts]]"
affects:
  - "[[security-model]]"
  - "[[PRD-E-Reader]]"
  - "Xano: DELETE /instant_stories/{id}"
features:
  - F-bookshelf
  - X-security
---

# Decision: let-only-parents-delete-finished-stories

## What we decided

Kyle, 08/12: delete is parent-only for finished stories; a child can still delete their own drafts. R8 (reviewed 10/12): `STORY_NOT_FOUND` payload, a child only their own Draft, safeguarding stories never.

## Why

Not discussed in session notes.

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Before R8, `DELETE /instant_stories/{id}` returned a plain-string 404 payload and had no parent check (found 08/12). In the app the story detail's "…" menu with "Delete story" is parent-only; 011's Story builder still deletes a child's drafts ([[012-bookshelf-reader-micro-prd]]).

## Related notes

- [[2026-12-08-002]], [[2026-12-10-001]]
