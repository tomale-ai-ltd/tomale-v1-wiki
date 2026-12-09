---
date: 2026-12-09
source: cursor
branch: repo-sync/2026-12-09
feature: 012-bookshelf-reader
---

# Added reading_progress to the generated data model

## What changed
- `scripts/update-data-model.mjs`: `reading_progress` added to the Core Content (Stories & Characters) domain (`user_data`), after `instant_story_pages`.
- `.specify/memory/data-model.md`: regenerated with `pnpm run update:datamodel`. New table plus other live schema drift (favourites, page audio, phonics fields, enum values).
- Commit `5e15917` on `repo-sync/2026-12-09` (local only, not pushed). No approved repo-sync item id, so the commit is not prefixed with an RS id.

## Decisions
- Kyle asked for this as a class C repo-sync change. Cursor committed the script edit and the full generated file. The data model is not hand-edited, so the other live drift stays in the same commit.

## Open questions / blockers
- No `Canonical/repo-sync/` note exists for this item, and none was approved. Kyle or Claude files the id and sets status.

## Next
- Push `repo-sync/2026-12-09` and open the PR when Kyle asks. CI `test` must be green before the PR is reported ready.
