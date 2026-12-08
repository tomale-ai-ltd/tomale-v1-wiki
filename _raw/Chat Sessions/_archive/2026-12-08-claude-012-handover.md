---
date: 2026-12-08
source: claude
feature: 012 bookshelf and e-reader (M5) — handover for a new chat
---

# Handover: start 012 (M5 Bookshelf and e-reader)

The post-011 documentation refresh and the Renovate clean-up are closed (04/12). Everything below is in the vault; verify against the sources rather than this note.

## Read first
- `Canonical/CURRENT.md` (PU-2026-12-08-01 pending), `Canonical/roadmap.md` M5, `Canonical/prd/PRD-E-Reader.md` (incl. §5a narration via the gateway), `Canonical/v1-feature-map.md` F-bookshelf, `Canonical/architecture/story-creation-flow.md` (story states and visibility), `Canonical/security-model.md`, `Canonical/backend-xano.md`, `Canonical/pre-launch-checklist.md` (two items tagged "Slice 300").
- Templates to copy the shape of: `Project/Plan/011-story-creation-micro-prd.md`, `Project/Plan/011-xano-prompts.md`, `Project/Design/011-story-creation/`.
- How we work now: [[own-each-fact-once-and-close-each-slice-with-one-batch]] and [[operating-model]] §3.3 (micro-PRD in the vault, copied to the repo's `.docs/prd/` in the prep commit) and §3.9 (slice close-out). Write a raw note when a backend batch is published or Kyle decides something.

## Known inputs for 012
- The 011 cover page (1106) has a disabled "Read" button: 012 replaces it with the reader; the story detail gets the "Sounds in this story" section from 1106.
- Read-to-me: the page-audio job executor (to build in Xano) calls the gateway's `POST /v1/tts` (live in dev and prod; HMAC; Chirp 3 HD `en-GB-Chirp3-HD-Autonoe`; MP3; cost headers for `token_usage`). The HMAC secret goes into a Xano env var when this is built. `ai_pipeline/create_tts_audio` is an unused prototype to delete.
- RS-2026-12-01-01: the app treats image URLs as short-lived (rule in `tomale-api.mdc`); the refetch-on-failure code is a 012 task.
- Constitution 1.7.0: every request through the typed client (`api/typed.ts`) with request-contract tests; child-facing words from the slice's `copy.md`.
- Pre-launch items tagged for Slice 300: explicit output list on `GET /instant_stories/{id}` (child trim), and remove the stray `?user_id=` from `hooks/useBookshelf.ts`.
- Generation still takes 10–15 minutes until the image pipeline cut-over.

## Questions to settle with Kyle at the start
- Is read-to-me (Xano page-audio jobs + `instant_story_pages.audio`) in 012, or a follow-on slice?
- Does 012 include Home dashboard work (M5h), or only Bookshelf, detail and reader?
- Reading progress on the device only (PRD), confirmed?

## Open, not blocking 012
- Text models to `gpt-6-luna` (IP-03 tests first; [[move-all-text-model-records-to-gpt-6-luna-together]]).
- RS-2026-12-04-05 (Expo patch alignment with the next dev build), RS-2026-12-08-01 (Renovate majors one at a time) queued; PU-2026-12-08-01/-02 proposed.
- MI: IP-09 image side, Xano Session A (about 15–17/12); gateway PR #21 needs the dev bootstrap re-applied.
- The weekly staleness check didn't run on Monday 07/12 (the Mac was asleep); it catches up next Monday.
