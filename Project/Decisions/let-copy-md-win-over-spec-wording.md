---
type: decision
title: "let-copy-md-win-over-spec-wording"
project: tomale-rn-v1
status: accepted
date: "2026-12-03"
related:
  - "[[2026-12-03-002]]"
  - "[[2026-12-04-001]]"
  - "[[011-story-creation-micro-prd]]"
affects:
  - constitution
  - "`.cursor/rules/tomale-api.mdc`"
  - "specs/011-story-creation/copy.md"
features:
  - F-story-chatbot
  - X-process
---

# Decision: let-copy-md-win-over-spec-wording

## What we decided

For every user-facing string, the slice's `copy.md` is the source of truth and wins over wording in `spec.md`, boards or other vault sources (Kyle; the S-040 reading-level pass approved 26/11, confirmed 03/12 when Cursor raised four conflicts).

## Why

After phone pass 2, Cursor found the spec, board 1102 and `copy.md` disagreeing on four strings (Edited/Changed, Suggested/For you, Untitled story/New story, Yes, let's practise/Yes, let's try) and had to guess. One home for child-facing words removes that guesswork; `copy.md` is the version that went through the reading-level pass.

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Cursor applied it in `4c37673` (Changed, For you, New story, Remove draft). Kyle's later copy changes on 03/12 went into `copy.md`: step 2 "Next", step 5 "Try some phonics?", "Yes, let's try" / "Not this time", Safe sheet "Not now", "You can choose up to 3." The rule is in constitution 1.7.0 and `tomale-api.mdc` through RS-2026-12-04-01 (`0660cc3`, PR #42).

## Related notes

[[2026-12-03-002]] · [[2026-12-04-001]] · [[011-story-creation-micro-prd]] · [[PRD-Chatbot-Story-Conversations]]
