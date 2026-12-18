---
type: prd
title: PRD-Chatbot-Story-Conversations
project: tomale-rn-v1
status: current
version: 3.1
date: 2026-04-14
last_verified: 2026-12-18
owner: vault
features:
  - F-story-chatbot
  - F-story-create
related:
  - "[[story-creation-flow]]"
  - "[[v1-feature-map]]"
  - "[[PRD-Parental-Oversight-Content-Approval]]"
---

# 📘 PRD: Chatbot-Driven Story Creation

> **Changes in 3.0 (04/12/2026, after 011 merged):** V1 is built (speckit 011, PR #41). This PRD keeps product intent only; endpoints and shapes are in `specs/011-story-creation/` and `api/openapi/xano.yaml` in the app repo, flow and moderation rules in [[story-creation-flow]], child-facing words in `specs/011-story-creation/copy.md` (which wins over spec wording). Changes against 2.1: the draft and its conversation are created when the chat opens (not when the idea is confirmed); suggestions come back from confirming the idea, and ideas and Surprise me are story actions; the cap env var is `story_monthly_limit` (4); themes and styles above the account's `plan_level` show as locked; phonics is prompt-only (graphemes up to the stage, the stage's own tricky words; reader highlighting is in 012, §5c; a printed phonics page is V2, [[v2-backlog]]); no `story-chat` record or AI-led turns.

> **Changes in 2.1 (24–26/11/2026, 011 scoping, Kyle; [[011-story-creation-micro-prd]]):**
> - **Guided chat (Kyle, 24/11):** scripted steps with tap cards, idea first (idea, characters 1–3, theme, art style, optional phonics, summary; Kyle 26/11). The AI helps in three ways, none needing a draft: three story ideas, characters and a theme suggested from the idea (with an in-app name match; a shared name picks the most recent character) and a "Surprise me" quick story (then the summary). Records `story-ideas` and `story-suggest` in `data_models`. No AI-led turns in V1. **Server-written conversation log (Kyle, 26/11):** creating the draft also creates its conversation (story type); every story step appends an event (idea versions, AI ideas and suggestions, Surprise me picks, choices, moderation outcomes, Make my story); the app never writes it and resumes the chat from the log (display-only events). The idea is moderated when confirmed: `CONTENT_REJECTED` keeps the person at the idea step, `SAFEGUARDING_CONCERN` shows a safe message (no automatic parent alert, internal review); 3 refusals in 30 days → `flag_account` ([[log-story-chats-on-the-server-with-a-safeguarding-outcome]]). The context-aware chatbot becomes the ideas record.
> - **Draft editing:** Draft only (`STORY_NOT_EDITABLE`); the draft is created when the idea is confirmed.
> - **Limit until M8:** a simple monthly cap at Make my story (default 4 = Free; `test_mode` accounts skip it), `ENTITLEMENT_LIMIT_REACHED` with `resets_at`, and an allowance the app can read. Parent sheet has no upgrade until M8.
> - **After "Make my story":** a being-made screen and card (progress from `images_remaining`), an in-app "ready" toast while the app is open, and a story cover page until the reader (012).
> - **Phonics:** Tomale Phonics is the only scheme, so the chat shows stages only; the story page gets a "Sounds in this story" section (stage, graphemes, tricky words).
> - **Pull to refresh** on Home, Create and the story lists.
> - **`/model` not used:** generation starts with Make my story ([[story-creation-flow]]).
> - §8's component-library question is closed (gluestack via the kit, 008).
>
> **Changes in 2.0 (B9, 29/10/2026):**
> - Live `conversations` table and endpoints replace `story_conversations`.
> - The status lifecycle is the live one (Draft → Preparing → In Queue → Done, Blocked on a moderation fail).
> - No `user_id` in requests; the story belongs to the creating profile.
> - Stories are 12 pages (13 images).
> - Generation takes 10–15 minutes, so the UI waits and an alert announces completion.
> - The entitlement limit is handled from day one ([[gate-image-generation-with-entitlements-at-story-creation]]).
> - Parental approval applies.
> - Custom tags and the separate form are out of V1.
> - Reviewed with Kyle (29/10): email verification first, a Story builder for drafts, child-safe limit handling, a context-aware chatbot prompt from `data_models`, backend prep listed.
> - Phonics focus added (Kyle, 29/10, [[add-phonics-focus-to-story-creation]]): an optional phase and stage choice that shapes the story text; no progress tracking.
>
> Slice 200 / expected speckit 008 ([[roadmap]] M4).

## 1. Overview
We are replacing the legacy CRUD-style "Create Story" flow (6.1.1–6.1.5 in Adalo) with a conversational chatbot workflow. The chatbot guides the user through story setup (title idea, theme, characters, artwork style) using the profile's existing characters and the theme and art-style catalogues, then hands over to the generation pipeline.

This feature will:
- Provide a more natural, engaging UX.
- Store progress in `instant_stories` (status lifecycle) and the conversation in `conversations`.
- Let the AI propose structured suggestions (characters, themes, art styles) as cards the user accepts or rejects.

## 2. Goals
- ✅ Replace multi-step CRUD forms with a **single chat-based flow** (UI cards handle most choices).
- ✅ Keep users engaged while they keep control of the final details.
- ✅ Save progress incrementally and allow resuming.
- ✅ Make the long generation wait pleasant and clear.
- ✅ Respect plan limits, moderation and parental approval.

## 3. Scope
### In-Scope
- Chat UI screen in RN (`(main)/create-story/chat.tsx`).
- Conversation persistence (`conversations`, `conversation_type = story`).
- AI replies with text plus structured suggestion cards.
- Selecting existing characters (shared by the household, [[share-characters-across-the-household]]), creating a new character (opens the Slice 100 form), selecting a theme and an art style (locked tiles for styles outside the plan, [[return-full-artwork-catalogue-with-locked-tiles]]).
- Generation hand-off and a waiting state; completion alert.
- **Email verified first:** creating a story needs a verified account email.
- **Story builder:** unfinished stories (Draft, with their conversation) are listed in a "Story builder" area on the create screen, so a user can pick one up later. The Bookshelf shows finished stories only.
- **Limits, child-safe:** see §6a.
- **Context-aware chatbot:** the system prompt comes from a `data_models` record and is filled with the household's context (§5a).
- **Phonics focus (optional):** the user picks a scheme, phase and stage from suggestion cards (or skips it). The story text then favours the graphemes taught up to that stage and includes that stage's tricky words (§5c). It's a creative setting only: no tracking or assessment of a child's progress ([[v2-backlog]]).
- **Language:** story text, ideas, suggestions and Surprise me are written in the English of the account's country (set at sign-up from the phone's region, changeable; unknown or non-English-speaking countries get British English). Changing the country affects new stories only ([[write-stories-in-the-english-of-the-account-country]]).
- Starting from a character: the "Create a story with this character" action on the Characters screen opens the chat with that character already selected ([[PRD-Characters]]).

### Out-of-Scope (V1)
- Custom tags (topics): the umbrella PRD's "Nice to Have"; no table exists.
- Multi-user collaborative creation.
- Conversation analytics (a normalised messages table).
- Vector search over large libraries (context is injected by Xano).
- 16- and 20-page stories (planning only).
- A separate form-based create flow: dropped, the chat's tap-cards cover it (Kyle, 29/10).

## 4. Built in 011
Guided chat with three AI helps (ideas, suggestions from the idea, Surprise me) on `data_models` records `story-ideas`, `story-suggest`, `story-surprise`; the idea moderated at confirm with the refused, safeguarding and strike outcomes; a server-written conversation log that resumes the chat; Stories to finish; the monthly cap with `GET /story_allowance`; the email check before making. Detail: [[story-creation-flow]], the 011 spec and the OpenAPI contract.

## 5c. Phonics focus
- **Live:** tables `phonics_scheme`, `phonics_scheme_phase`, `phonics_phase_stage`, `phonics_grapheme`, `phonics_exceptions` and their stage links; endpoints `GET /phonics/phonics_schemes` and `GET /phonics/phonics_schemes/{id}/stages`; functions `phonics_graphemes_up_to_stage` and `phonics_exceptions_up_to_stage` (and the per-stage versions).
- **Selection:** by the user, through suggestion cards in the chat (stage cards only (Tomale Phonics is the only scheme), with plain-language labels such as "Phase 2: first sounds"). The chatbot may suggest it ("Would you like this story to practise some sounds?") but never chooses for the user. Skipping it leaves generation unchanged.
- **Generation:** page_text appends the graphemes up to and including the stage and the stage's own tricky words to the story prompt (Kyle 02/12): use words built from these graphemes where possible, include these tricky words, keep sentences short. No automated decodability check in V1.
- **Display:** the story detail shows the phonics focus (e.g. "Phase 3, week 2"); after the text, a separate tagging step marks the words that use the stage's own graphemes (sound from the Tomale Phonics grapheme), and the reader can highlight them and the tricky words; existing phonics stories are backfilled ([[highlight-phonics-sounds-in-the-reader-from-a-tagging-call]]). The 011 cover page shows 'Sounds in this story'; the story detail gets it in 012.

## 6. Frontend Requirements
- **Chat UI:** text bubbles and suggestion cards (themes, characters, art styles). Built with the kit (gluestack v5).
- **Story builder:** list of unfinished stories (title so far, characters, last edited), tap to resume the chat.
- **Waiting screen** after hand-off: progress based on `images_remaining`, and "we'll let you know" so the user can leave.

## 6a. Limit reached
The story and its conversation are kept as a **Draft** in the Story builder, so nothing is lost.

- **Child profile:** a friendly lock card: "You've made lots of stories this month! New ones unlock on <date>." No prices and no purchase buttons. An **"Ask a grown-up"** button goes to the profile picker → PIN → the parent's plan screen, using the route-resume rule in [[PRD-Parental-Oversight-Content-Approval]] §8a.
- **Parent profile:** the same message with the upgrade options ([[PRD-Subscription-Entitlement-System]]).

Apple and Google both expect purchases in apps used by children to sit behind a parental gate, and no purchase prompts aimed at children. The PIN is that gate. Exact wording to check against the current App Store and Google Play family policies before launch.

## 7. User Flow
1. User selects **"Create Story"** → draft `instant_stories` record (Draft).
2. `POST /conversations` starts a conversation linked to the draft.
3. The user chats and taps cards; each choice updates the draft.
4. When the minimum fields are present, the user confirms → `POST /instant_stories/{id}/model`.
5. The backend checks entitlements (limit reached → story stays in the Story builder, §6a), generates text, runs moderation and queues 13 images.
6. Moderation outcome: Pass → normal; Parental Approval → finished but locked for the child until a parent approves; Fail → Blocked with a kind message.
7. On completion (Done) an in-app alert links to the story, which appears on the Bookshelf.

## 8. Open Questions
- **Component library** for the chat and cards: the constitution names NativeBase, which isn't installed and, as far as I know, is no longer maintained (its successor is gluestack-ui). Choose before Slice 100 (roadmap M1): gluestack-ui, Tamagui, React Native Paper, or custom components on Reanimated.
- Clean-up period for untouched drafts.

Resolved 29/10: email verification required before creating; full chat history kept per story; no separate form; the child's waiting view is settled in [[PRD-Parental-Oversight-Content-Approval]].
