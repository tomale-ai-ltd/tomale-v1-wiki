---
date: 2026-12-01
source: cursor
branch: fix/golden-character-ids
feature: 002-eval-harness
---

# Golden-set character `id` for judge

## What changed
- `eval/golden/v1/golden-set-v1.json`: each character gets `id` from `source_character_id` (string) or `name`.
- `GOLDEN_SET_SHA256` → `d7c8483b…54527`. PR #9; `test` green.

## Decisions
- Kyle preferred data fix over changing judge to read `source_character_id`.

## Open questions / blockers
- CLI judge still passes all story characters and empty portraits — separate code follow-up.

## Next
- Stop after CI green.
