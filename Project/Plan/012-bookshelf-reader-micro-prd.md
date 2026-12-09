# 012-bookshelf-reader -- Bookshelf and e-reader -- Find a story, read it, hear it #

<!--
Micro-PRD for speckit 012 (roadmap M5, Slice 300). Drafted by Claude 08/12; Kyle's answers of 08/12 folded in (parent-only delete, read-to-me off by default, dev gateway); route choice pending.
Cursor copies it to `.docs/prd/012-bookshelf-reader.md` in the prep commit, before `/speckit.specify` (operating-model §3.3). Vault copy is the master until the spec exists.
Sources: [[PRD-E-Reader]] (2.1, incl. §5a), [[v1-feature-map]] F-bookshelf, [[story-creation-flow]], [[security-model]], [[backend-xano]], [[pre-launch-checklist]] (two Slice 300 items), [[read-stories-aloud-with-google-tts-through-the-gateway]], the 011 cover screen (1106).
Checked 08/12 against: app repo main `3ce35b3`, Xano mirror `6c0ed0f` (sync 04/12), gateway main `07049a3` (`contracts/gateway.openapi.yaml`).
Kyle's 08/12 answers: read-to-me is in 012 and never holds up a story; Home dashboard (F-home) is out; reading progress goes on the server per profile, with an estimated reading time (reverses the V2 backlog line); the reader opens in single page on phones and book spread on large screens (superseded 09/12: single page only, spread dropped).
Backend: [[012-xano-prompts]] (R0–R12, Postman folder 10). App work on Bookshelf and detail can start once R1 and R5–R7 are published; the reader's audio needs R0–R4 (and a narrated story) before the phone pass.
Mock-ups: Design canvas "Tomale Bookshelf and reader screens (012)" (https://claude.ai/artifact/RMx6wfvjQoq1hncJESyGiB), boards 1201–1205 and 1208 (1207 controls is a state of 1205; the 1206 spread was dropped 09/12), exported to `Project/Design/012-bookshelf-reader/` with a README of states. Cursor copies that folder into `specs/012-bookshelf-reader/design/`; it can't open the canvas.
-->

## Goal

A child or parent finds a finished story on the Bookshelf, opens it, and reads it full screen in landscape like a real book: turning pages with a swipe, with Tomale reading it aloud if they want. Tomale remembers where they got to and which stories they've finished, on any of the family's devices.

## Screen flow

- **Bookshelf tab (1201)** replaces the placeholder. At the top, **Carry on reading**: the stories this profile has started, as the 008 parallax carousel from the kit (centre cover large with a play button, title and "Page 4 of 12" with a progress line; neighbours peek, tilt back and fade; hidden when nothing is started). Below, **All stories**: a grid of story cards that fades in with a short stagger (Reanimated; Reduce Motion: no stagger), newest first: cover picture (the book mark on a soft teal tile until there is one), title, and a "Read" ribbon once this profile has finished it. A story they've started but not finished shows a thin progress line under the cover. Pull to refresh (011's book mark). Empty state: "Your stories will live here." with "Make a story" (opens the 011 chat).
  - **Search, filter, sort and favourites (as on Characters):** above the grid, the kit's `SearchField` ("Search stories"; matches the title and character names, in the app), a sort button (Newest, the default; Oldest; A to Z) and the filter chips All · ★ Favourites · Not read yet, styled like `FilterChips` (selected = `ink` fill). Each card has the character card's star button (top right, 44-point white circle; filled sunflower when a favourite); favourites come first within the chosen sort, as on Characters. Any profile can star a story, and the star is on the story itself, so it shows for everyone in the household (Characters' rule). While searching or on a filter other than All, the Carry on reading carousel hides. Empty results: "No favourites yet. Tap the star on a story to add one." · "No stories match "pip"." · "You've read them all!". Waiting cards have no star.
  - **Child:** their own finished stories, plus 010's "Waiting for a grown-up" card for stories held for approval (tap opens the 010 WaitingSheet, never the story).
  - **Parent:** every finished story in the household. A story still awaiting approval shows a small "Needs your OK" tag and opens the 010 approval screen.
  - Stories being made or blocked aren't on the Bookshelf (being made stays on Home and Create).
- **Story detail (1202)** is the 011 cover screen (1106) grown up: cover, title, subtitle, characters, the phonics line and **"Sounds in this story"** (already built in 011), and a **"Read"** button, now live. If the profile has started it: "Carry on reading" (page N of 12) plus a smaller "Start again". Parent only: "…" menu with "Delete story" (confirmation sheet: "Delete this story? It will go from everyone's Bookshelf."). A star button (top right, next to the parent's "…") favourites the story. Ready toast, approvals and alerts keep opening this screen.
- **Pour to read (1203–1203c):** tapping Read keeps the screen portrait and starts a wordless pour: a small phone drawing rocks from upright to sideways, and as the child turns the phone, Tomale's coral-to-orange liquid (the hero gradient) fills the screen from the side going down, its surface staying level with the floor. At the landscape line (about 0.85 of the way, after at least 800 ms of pouring) the wash covers the screen, one soft haptic plays, the reader locks landscape underneath, and the reader cover fades in. Tilting back before that drains the liquid; a phone lying flat never opens the story. Reduce Motion: the still phone picture and a cross-fade, no tracking. No sensor (web, simulator) or a sensor error: the 1203 card with "Turn your phone sideways to read" and one tap to open the story. If the platform refuses the landscape lock (iPad not full screen), stay on the pour screen; never a portrait reader. The sentence is always the screen's accessibility label. Tilt comes from `expo-sensors` (accelerometer), the lock from `expo-screen-orientation`; no Skia or gradient library (one `react-native-svg` gradient driven by Reanimated).
- **Reader cover (1204):** the cover picture full screen, title and subtitle, a big round play button, and a close button. Play opens page 1, or the saved page.
- **Pages (1205):** one layout only: the single page (Kyle 09/12; the book spread is dropped from V1). It gives the picture most of the screen (about two thirds, edge to edge, top to bottom) and sets the text in a cream column on the right with a small "Page 4 of 12" eyebrow; text that doesn't fit scrolls inside the column, with a soft fade and a "More" hint at the bottom. A thin progress line runs along the bottom of the picture. Pages change only by swiping (right-to-left forward, left-to-right back, with a page-turn animation; Reduce Motion: a cross-fade): no on-screen arrows, to save space. A vertical drag in the text column scrolls the text; a horizontal swipe anywhere turns the page.
- **Finished (1208):** turning past the last page shows a celebration splash over it: a card springs up with the main character's picture and a star, "The End", "[Title] is on your Bookshelf with a Read ribbon.", one confetti burst (Reduce Motion: none), "Read again" and "Bookshelf". It replaces a separate end page.
- **Controls (1207):** hidden while reading; tap the picture to show them, they fade after 4 seconds. Round 52-point icon buttons over the picture: close (top left); **Read to me**, **Turn pages for me** and, on phonics stories, **Sounds** (bottom left), each with an accessibility label. While Tomale reads, a small "Reading" chip sits next to the page number even with the controls hidden.
  - **Read to me:** Tomale's voice reads the page. With autoplay on, the page turns about a second after the narration ends and the next page starts. Turning the page by hand stops the current narration and starts the next page's. A page whose narration isn't ready yet shows the control greyed out with "Tomale's voice is still getting ready" (once per story); reading carries on silently.
- **Show the sounds (phonics stories only):** a "Sounds" button joins the controls when the story has a phonics focus. On, the stage's tricky words are bold with a sunflower underline, and the focus sounds are coloured inside the words that use them ("r**ai**n", "b**oa**t"). It stays on for that profile on this device. The highlight appears with the page (a one-off shimmer is fine; nothing loops). Sound highlights come from `phonics_words` on each page, written by a separate tagging call after the text (R11; only for stories made with a phonics focus, only the stage's own graphemes, using the sound Tomale Phonics gives each grapheme), not from matching letters (which would mark "said" as an "ai" word). Existing phonics stories are backfilled. A page whose `phonics_words` is null (tagging failed or not run yet) shows the tricky words only (an exact word match against the stage's `tricky_words`).
- **Couldn't load (shared):** a story that won't load shows "We couldn't open this story." with "Try again" and "Back". A page picture that fails to load refetches the story once (signed links expire, see below), then shows the cream tile with the page text.

## Scope (this slice only)

- **Bookshelf list:** `GET /instant_stories?status=Done` through the typed client. Replaces `hooks/useBookshelf.ts` (and its stray `?user_id=` param, a pre-launch item) and the placeholder `StoryStore` use. Each item now carries `reading {last_page, read, last_read_at}` for the active profile (null when never opened). Child awaiting cards come back as today (`approval_state: "awaiting"`, no cover).
- **Story detail and reader:** `GET /instant_stories/{id}` (one call opens both). Pages come ordered with `image.url`, `text` and, new, `audio.url` (null until narrated). The detail now has an explicit output list, so a child no longer receives the parent-only approval fields (pre-launch item). `reading` as above.
- **Progress and reading time:** `POST /instant_stories/{id}/reading {last_page, seconds}` after each page turn (debounced to one call per 10 s), on close and when the app goes to the background. `seconds` is the reading time since the last report, counted only while the reader is in the foreground and something is happening: the clock pauses after 2 minutes with no page turn, tap or narration playing, so a phone left open on page 3 doesn't count as an hour of reading. The server marks the story read when `last_page` reaches the last page and returns `reading`. A local copy (Zustand persist, per profile and story) keeps the reader working offline; unsent reports are retried on the next open. On open, the newer of the server's and the device's `last_read_at` wins.
- **On the device:** the reader's toggles per profile in Zustand persist. Nothing else about reading is stored on the device after a report is accepted.
- **Narration:** plays `audio.url` with `expo-audio`; read-to-me and autoplay toggles remembered per profile on the device, both off by default for everyone (Kyle 08/12). Narration never blocks a story: a story is Done when its pictures are, and pages without audio play silently.
- **Delete:** `DELETE /instant_stories/{id}` from the detail, parent only (the server now refuses a child except for their own drafts, which 011's Story builder still deletes). `STORY_NOT_FOUND` → back to the Bookshelf with "That story isn't here any more".
- **Image and audio links:** treat both as short-lived (`tomale-api.mdc`, RS-2026-12-01-01): never cache past expiry or persist them; on a failed load refetch the story once, then show the fallback. This is the 012 task that RS item left open. Older native URLs must keep working.
- **Orientation:** the app stays portrait everywhere except the reader, which is landscape only (both sides). `expo-screen-orientation` locks portrait at the root and landscape in the reader, so `app.config.js` `orientation` and the iOS/Android settings change to allow landscape. New native modules (`expo-audio`, `expo-screen-orientation`, `expo-sensors`) mean a new dev build: do it with the queued Expo patch alignment (RS-2026-12-04-05). Check that iPad, which today rotates freely, is locked to portrait outside the reader.
- **Typed client and tests:** every request through `api/typed.ts` with request-contract tests (constitution 1.7.0); new response shapes recorded in `api/openapi/overrides.yaml` with fixtures, since Xano exports built responses as empty objects.
- **Copy:** the child-facing words above seed `specs/012-bookshelf-reader/copy.md`, which wins over spec wording ([[let-copy-md-win-over-spec-wording]]). British English; "story", never "book" (books are the printed product).

## Out of scope

- Home dashboard (F-home, M5h): later, once its PRD is written. Home keeps its 011 lists.
- The store's preview mode (gift message, "continue to payment"): built with the Store (013). The reader takes a `mode` prop so 013 can add it.
- Read-along (highlighting the sentence or word being narrated): a follow-on slice, with narration per sentence (Chirp 3 HD gives no word timings). the book-spread layout (dropped 09/12), Toniebox, downloads, PDFs, offline audio files, custom fonts.
- Showing anyone reading stats in the app (parents included): the data is for Tomale's own product metrics for now.
- Per-page reading time, which pages were skipped, narration listening time.
- The public Library and sharing.

## Design notes (for the mock-ups)

- Bookshelf cards in a two-column grid (three on large screens), 3:2 covers, 48-point targets; the "Read" ribbon in the accent colour, top right; the progress line `accent` on `surface-sunken`.
- Reader: cream page colour for text, the story font at a large reading size (to confirm in the mock-ups), text never on the picture in single page (the panel sits beside or over a soft gradient edge, never under text).
- Controls are large, round, semi-transparent white buttons with 48-point targets, grouped top (close, progress) and bottom (read to me, autoplay, sounds).
- Motion through the kit's Animate React Native components; every animation respects Reduce Motion.

## State Management

`store/readingStore.ts` (Zustand persist, keyed by profile id): `{[story_id]: {last_page, read, last_read_at, unsent_seconds}}`, the read-to-me, autoplay and sounds toggles. Cleared with the other household caches on sign-out, Start again and a new sign-in (`store/clearHousehold.ts`). The Bookshelf list and the open story are in memory and refetched on focus; no image or audio URL is persisted.

## Data the app needs (from [[012-xano-prompts]])

- `audio` per page on `GET /instant_stories/{id}` (null until narrated), with an explicit output list (child trim).
- `reading {last_page, read, last_read_at}` on the list and the detail, for the active profile.
- `POST /instant_stories/{id}/reading {last_page, seconds}` → `{reading}`.
- `phonics_words` per page on `GET /instant_stories/{id}` (`[{word, grapheme}]`; null until tagged, `[]` when none found).
- `is_favourite` on the list and detail; `PATCH /instant_stories/{id}/flags {is_favourite}` (R12, as `PATCH /characters/{id}/flags`).
- `DELETE /instant_stories/{id}`: parent only (a child only their own Draft), refusals with `payload.code`.
- No new error codes: `PARENT_PROFILE_REQUIRED`, `STORY_NOT_FOUND` and `STORY_NOT_READY` are already live (constitution 1.7.0). The constitution's note that `STORY_NOT_READY` is an order of an unfinished story widens to "or reading progress on one" (a PATCH in the prep commit).

## Risks and checks

- **The reader's landscape lock is the riskiest app change:** it touches the root layout and native config. Smoke-test it on the phone mid-slice ([[run-one-phone-pass-at-the-end-of-each-slice]] allows that for risky foundational changes).
- **Page turn:** the page-curl library or a custom Reanimated turn is decided in the plan after a quick prototype (PRD §8).
- **Image pipeline Session A (about 15–17/12)** also edits `image_worker_tick` and the executors. R3 and R4 should be published before Session A starts, or after it, never interleaved.
- **Audio files are public URLs**, like images, until the image pipeline cut-over and the M9 migration move stored files to signed links.
- **Estimate:** 3–5 days in the roadmap; with server-side progress and the page-audio backend, plan on 5–6.
