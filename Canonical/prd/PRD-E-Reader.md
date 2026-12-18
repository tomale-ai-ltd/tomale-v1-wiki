---
type: prd
title: PRD-E-Reader
project: tomale-rn-v1
status: current
version: 2.2
date: 2026-04-14
last_verified: 2026-12-18
owner: vault
features:
  - F-bookshelf
related:
  - "[[v1-feature-map]]"
  - "[[PRD-Store-Orders]]"
---

# 📘 PRD: Immersive E-Reader Experience

> **Changes in 2.0 (B9, 29/10/2026, reviewed with Kyle):**
> - One reading layout, a single page (picture about two thirds, text beside it), with right-to-left page turns; the book spread is dropped from V1 (Kyle 09/12, [[use-the-single-page-reader-layout-on-every-screen]]).
> - "Read to me" uses narration through the image gateway (§5a), not device speech.
> - Reading is landscape-only; a story is marked read on reaching the last page.
> - Progress, read status and an estimated reading time are kept on the server per profile, so they follow the child across the family's devices (Kyle 08/12, [[store-reading-progress-on-the-server-per-profile]]).
> - No downloads or PDFs.
> - Child locked card for stories awaiting approval.
> - The reader doubles as the pre-payment order preview.
> - Backend prep listed.
>
> Slice 300 / speckit 012 ([[roadmap]] M5). Scope updated by Kyle's 08–09/12 decisions; screens and shapes are in [[012-bookshelf-reader-micro-prd]]. The Home dashboard is not part of this PRD's slice.

## 1. Overview
The current story view (6.2.1.1) is a static text/image display. For V1, we will deliver a **premium, immersive e-reader** that feels like a real book: fullscreen landscape reading, page-turn navigation, generated read-aloud narration and autoplay. The same reader previews a book before a printed copy is ordered.

## 2. Goals
- ✅ Fullscreen, landscape-only reading with minimal UI.
- ✅ One layout on every screen: a **single page** (picture about two thirds, text beside it).
- ✅ Page turns that feel like a book: swipe right-to-left, with a page-turn animation.
- ✅ Natural-sounding read-aloud with autoplay.
- ✅ Resume where you left off on any of the family's devices, and mark stories as read.
- ✅ Preview mode for orders (cover, pages, gift message).
- ✅ Groundwork for later features (word highlighting, synced narration, Toniebox).

## 3. Scope
### In-Scope
- Bookshelf index (the profile's visible stories, with a "Read" badge) and story detail, with search, sort, filters (All, Favourites, Not read yet) and favourites as on Characters; favourites are shared by the household ([[add-search-filters-and-household-favourites-to-the-bookshelf]]).
- `read.tsx` under the shared `stories/[id]` routes.
- **Landscape lock:** the reader opens only in landscape; a rotation prompt blocks until the device is turned. No portrait fallback.
- Fullscreen cover page (title, subtitle, play button).
- **Layout:** one layout, the single page: the picture takes about two thirds, with the text beside it.
- **Navigation:** horizontal swipe right-to-left to go forward (left-to-right back), with a page-turn (curl/flip) animation. Tapping the page edge also turns the page.
- **Read to me:** plays the page's generated audio; autoplay turns the page when narration ends. Narration is made in the background after the pictures and never holds up a story; a page without audio plays silently. Read-to-me and autoplay are off by default for every profile ([[narrate-pages-in-the-background-without-holding-up-stories]]).
- **Show the sounds (phonics stories):** a Sounds control highlights the stage's tricky words and focus sounds, from words tagged after the text; untagged pages show tricky words only ([[highlight-phonics-sounds-in-the-reader-from-a-tagging-call]]).
- Overlays: progress indicator, sound/autoplay toggles, close button.
- **Progress, read status and reading time** on the server, per profile: last page, "read" once the last page is reached, and an estimated reading time. The device keeps an offline copy and the reader toggles. Reading time is foreground time, paused after 2 minutes idle, with no per-page timings; it isn't shown in the app for now and is deleted with the account.
- **Delete:** parent only for finished stories; a child can delete only their own drafts ([[let-only-parents-delete-finished-stories]]).
- **Preview mode** for the store: same reader, with the gift message shown on the first page (where it's printed), opened from checkout.
- Locked "Waiting for a grown-up" card for stories awaiting approval (child profiles).

### Out-of-Scope (V1)
- Downloads, PDFs or offline audio files.
- Read-along: sentence highlighting in time with narration (a follow-on slice).
- The book-spread layout.
- Custom fonts / advanced accessibility options.
- Toniebox or external device integration.
- The public Library and story sharing.

## 4. Data Model
### **instant_stories** (live)
`id`, `title`, `subtitle`, `cover_image`, `status`, `status_moderation`, `parental_approval_required`, `parent_approved`, `completed_at`

### **instant_story_pages** (live)
`id`, `instant_stories_id`, `page_number`, `text`, `image`, timestamps. **To add:** `audio` (file) for the narration.

### On the device (per profile)
An offline copy of `{story_id: {last_page, read: bool}}` and the reader toggles, in Zustand persist. The server copy, per profile, is the record.

## 5. API Endpoints (`app` group)
- `GET /instant_stories` → bookshelf cards (lightweight projection, [[split-list-and-detail-projections]]).
- `GET /instant_stories/{id}` → full story with ordered pages (detail projection); **to add:** each page's `audio` URL.
- `DELETE /instant_stories/{id}` → soft delete (parent only for a finished story; a child only their own Draft).

## 5a. Backend prep (from the generated [[Repos/tomale-rn-test/memory/data-model|data-model]] and the live code)
**Live:** story list and detail endpoints; the image gateway's `POST /v1/tts` (live in dev and prod 04/12): Google Cloud TTS Chirp 3 HD, `en-GB-Chirp3-HD-Autonoe` by default (an allowlist of en-GB Chirp 3 HD voices), `eu` endpoint, MP3 at 44.1 kHz, rate 0.9, -5 dB, HMAC-signed by Xano, up to 4,500 bytes of text per call. `ai_pipeline/create_tts_audio` is an unused prototype to delete.

**To build:**
1. **`instant_story_pages.audio`** (file field).
2. **Narration jobs:** after the page text passes moderation, queue one narration job per page (a new `page-audio` job type on the existing job queue, so retries and logging come free). The executor calls the gateway's `/v1/tts` and saves the returned MP3 to the page (not Google Drive). Narration runs in the background after the pictures and never holds up a story; a page without audio plays silently.
3. **`data_models` record** of type `page-audio`: the voice (sent as `voice`, allowlisted by the gateway) and any settings the gateway allows, so the voice can change without code; speaking style comes from the voice, rate and volume (Chirp reads the text verbatim, no instructions).
4. **Detail projection** includes `audio` per page.
5. **Costs** recorded in `token_usage` like other AI calls, from the `X-Tomale-Characters` and `X-Tomale-Cost-Usd` response headers; narration counts within the story's generation (no separate limit).
6. **Backfill:** a manual function to narrate existing finished stories.
7. **Postman `_tests`:** story detail returns audio for every page once Done.

## 6. Frontend Requirements
**Route:**
```
stories/[id]/read.tsx   (the shared stories/[id] routes)
```
**Components:**
- **RotationPrompt**: blocking modal with blurred background, animated "turn your device" prompt.
- **CoverScreen**: fullscreen cover image + title/subtitle + play button + close button.
- **ReaderPager**: horizontal pager, right-to-left forward, with a page-turn animation.
- **PageSingle**: the one layout (the book spread is dropped from V1).
- **ControlsOverlay**: hidden by default, tap to reveal; progress, autoplay, sound, Sounds (phonics stories), close.
- **AudioPlayer**: plays the page audio (`expo-audio`), drives autoplay.
- **PreviewBanner** (preview mode): "Looks good → continue to payment"; the gift message appears on the first page.

**Libraries:** expo-screen-orientation, expo-blur, expo-audio, react-native-reanimated + react-native-gesture-handler (page-turn), zustand. A page-curl library to evaluate in the 009 plan.

## 7. User Flow
1. User taps **"Read"** on story detail.
2. If the device is in portrait, **RotationPrompt** blocks until it's turned; then **CoverScreen** loads.
3. On Play → **ReaderPager** opens at page 1 (or the saved page).
4. Swipe right-to-left (or tap the right edge) to turn the page; tap the middle to show controls.
5. Read to me: narration plays; with autoplay on, the page turns when it ends.
6. Reaching the last page marks the story read; the Bookshelf shows the badge.
7. Close → back to story detail; position saved.

**Preview mode:** from checkout, the same reader opens with the gift message; continuing returns to payment.

## 8. Open Questions
- Page-curl animation library vs a custom Reanimated turn: decide in the 009 plan after a quick prototype.
- Voice choice and speaking style for narration (test a few with children).

Resolved 29/10: generated audio for read-aloud; landscape only, no portrait fallback; read is marked on the last page.

Resolved 08–09/12: single page on every screen (Kyle 09/12); progress on the server per profile (Kyle 08/12, replacing progress on the device).
