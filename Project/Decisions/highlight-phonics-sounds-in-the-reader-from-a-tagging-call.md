---
type: decision
title: "highlight-phonics-sounds-in-the-reader-from-a-tagging-call"
project: tomale-rn-v1
status: accepted
date: "2026-12-09"
related:
  - "[[2026-12-09-001]]"
  - "[[2026-12-10-001]]"
  - "[[add-phonics-focus-to-story-creation]]"
  - "[[move-all-text-model-records-to-gpt-6-luna-together]]"
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[012-xano-prompts]]"
affects:
  - "[[v1-feature-map]]"
  - "[[PRD-E-Reader]]"
  - "[[PRD-Chatbot-Story-Conversations]]"
  - "[[v2-backlog]]"
  - "Xano: phonics/tag_story_words, generate_story_page_text, admin/backfill_phonics_words, data model tomale_phonics_tag_v_1_0"
features:
  - F-phonics
  - F-bookshelf
---

# Decision: highlight-phonics-sounds-in-the-reader-from-a-tagging-call

## What we decided

Kyle, 09/12:

1. **Show the sounds is in 012:** on phonics stories, a Sounds toggle in the reader highlights the stage's tricky words and the focus graphemes inside the words that use them. Older stories (or pages not yet tagged) show tricky words only.
2. **Sound words come from a separate tagging call after the text** (new `phonics-tag` data model, `phonics/tag_story_words`), not from the story-text call; the story-text record (id 20) is unchanged. Only for stories with a phonics focus; only the stage's own graphemes; pronunciation follows the Tomale Phonics grapheme's `ipa` and `example_words`, no separate accent rules for now. Existing phonics stories (very few) are backfilled.
3. Read-along highlighting (sentence-level, narration per sentence) is a follow-on slice. Accent-aware phonics (regional vowels, other countries' schemes) is parked as a research question, not V1.

This changes the feature map's "reader highlighting is V2" for F-phonics.

## Why

Grapheme highlights come from target words, not letter matching (which would mark "said" as an "ai" word). Read-along waits because Chirp 3 HD has no word timings.

## Alternatives considered

Returning the target words from the story-text call (dropped in the R11 scope); letter matching.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

R11 built 10/12: R11a data model row `tomale_phonics_tag_v_1_0` (gpt-6-luna, temperature 0), R11b `phonics/tag_story_words`, R11c async hook in `generate_story_page_text` after In Queue (phonics stories only) and `admin/backfill_phonics_words`. Open check: whether gpt-6-luna accepts a temperature with reasoning_effort none, and the quality of the tagged words (end-of-build test list).

## Related notes

- [[2026-12-09-001]], [[2026-12-10-001]]
- [[add-phonics-focus-to-story-creation]]
