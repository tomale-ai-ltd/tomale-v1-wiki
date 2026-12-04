---
date: 2026-12-03
source: cursor
branch: 011-story-creation
feature: 011-story-creation
---

# page_text body instant_stories_id

## What changed
- Commit on `011-story-creation`: POST `/instant_stories/{id}/page_text` now sends `{ instant_stories_id }` via `storyPageTextBody` in `makeMyStory.ts` (Make my story + Try again). Jest in `story-api-bodies.test.ts` asserts the body. Audited other 011 request body/query required fields vs `api/client.ts`; only page_text was missing.
- 011 Jest suites: 13 passed / 42 tests. `pnpm typecheck` green. Not pushed.

## Decisions
- Cursor chose a shared `storyPageTextBody` helper (same pattern as `storyCharactersBody`) so Make my story and Try again share one call site (`startPageText`).

## Open questions / blockers
- None.

## Next
- Phone re-check Make my story / Try again; confirm page_text 400 is gone.
