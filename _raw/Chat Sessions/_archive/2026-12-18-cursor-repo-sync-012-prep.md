---
date: 2026-12-18
source: cursor
branch: repo-sync/2026-12-18
feature: RS-2026-12-09-01, RS-2026-12-09-02
---

# Repo-sync batch: 012 prep copy and STORY_NOT_READY PATCH

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-rn-test/pull/46 on `repo-sync/2026-12-18`. GitHub `test` passed in 1m36s (run 50298617203).
- `7114d70` RS-2026-12-09-01: copied the vault micro-PRD to `.docs/prd/012-bookshelf-reader.md` and the design folder (not `_to_delete/`) to `specs/012-bookshelf-reader/design/`.
- `e7866d1` RS-2026-12-09-02: constitution PATCH 1.7.0 → 1.7.1. `STORY_NOT_READY` covers ordering, reading progress and favourites. Sync Impact Report at the top. Same sentence in `.cursor/rules/tomale-api.mdc`.
- `96366a8` dropped the `PageSpread.dc.html` row from the repo copy of the design README. The vault README is unchanged.

## Decisions
- Kyle said both items are approved. The vault notes still say `status: queued`. Cursor did not edit them.
- `PageSpread.dc.html` is listed in the design README and only lives under `_to_delete/`, so it was not copied.

## Open questions / blockers
- Kyle or Claude to set both item statuses. Kyle asked to drop the `PageSpread.dc.html` row from the repo README only.

## Next
- Review and merge PR 46. Specify for 012 has not been run.
