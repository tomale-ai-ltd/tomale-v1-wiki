---
date: 2026-12-03
source: cursor
branch: 011-story-creation
feature: 011-story-creation
---

# 011 phone pass 2 — S-055 to S-059

## What changed
- `c790680` 011 fix S-055: page_text false Problem from 20s timeout and missing preconditions.
- `432db79` 011 fix S-056: always server-resume drafts opened from Stories to finish.
- `f75d2d1` 011 fix S-057: pull refresh and draft delete must refetch and replace lists.
- `4103ee3` 011 fix S-058: keep chat turns in time order; idea tap fills only.
- `7231c07` 011 fix S-059: match Create/chat UI to boards (idea box, drafts, theme/style/phonics, dark).
- `a8f6fab` 011 fix S-059: tighten StoryDraftCard typing after draft list mapper.
- Verified: `pnpm exec jest .tests/story-` (11 suites / 34 tests pass); `pnpm typecheck` clean. No push. Metro/simulator untouched.

## Decisions
- S-059 followed the numbered phone-pass list where vault sources disagree (see open questions).
- Reduce Motion (S-059.13): `BookmarkRefresh` already gates the bobbing bookmark. With Reduce Motion **on**, only the plain system `RefreshControl` spinner shows (tint = band). With Reduce Motion **off**, the system spinner plus the bobbing bookmark overlay show while refreshing.

## Open questions / blockers
- Draft edited line: this round uses **Edited N days ago** (spec US3 + your list). `copy.md` Create still says **Changed**. Which should stick?
- Theme tag: this round uses **Suggested** (spec + board 1102 + your list). `copy.md` says **For you**.
- Phonics Yes button: this round uses **Yes, let's try** (`copy.md` + your list). Spec + board 1102 say **Yes, let's practise**.
- Draft empty title: this round uses **Untitled story** (spec US3 + your list). `copy.md` Create fallback is **New story**.

## Next
- Phone re-check S-055–S-059 on device (Make my story timeout path, draft resume, pull/delete, chat order, UI/dark/RM).
- Resolve the four copy conflicts above, then align `copy.md` or the UI.
