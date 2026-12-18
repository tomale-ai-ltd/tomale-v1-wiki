---
type: living-doc
title: CURRENT
project: tomale-rn-v1
status: current
version: 2.9
date: 2026-10-24
last_verified: 2026-12-18
owner: vault
related:
  - "[[roadmap]]"
  - "[[v1-feature-map]]"
  - "[[knowledge-architecture]]"
---

# CURRENT: where Tomale V1 stands

Start here. One page, updated whenever the phase or the next step changes. Last updated 18/12/2026.

## Now

- **Phase:** M4 Make a story **done**: speckit 011 merged 04/12 (PR #41, main `c98296e`) after four phone passes. Guided story chat (idea or Give me ideas / Surprise me, suggested characters and theme, art style, optional phonics, Make my story), server-side idea moderation with the safe-message sheet, the monthly cap and Limit sheet, Stories to finish, a being-made card, ready toast and cover page. Child-facing words follow `specs/011-story-creation/copy.md`, which wins over spec wording. M1–M3 and M3a done by 24/11.
- **Backend:** Phase 1 signed off 23/10. 011 added the story-creation endpoints, the server-written conversation log, idea moderation with strikes and safeguarding alerts, a cap of 4 stories a calendar month (`test_mode` exempt) until M8, and 20 AI calls an hour per account. `GET /auth/me` returns `plan_level` and `subscription_active`. Postman 394/394 on 03/12 ([[test-suite]]); rules in [[backend-xano]].
- **Image pipeline (MI):** G1 passed conditionally 02/12 (`gemini-flash-eu-styled`; conditions in [[PRD-Image-Pipeline]] §6). Gateway early slice (speckit 003) **live in dev and prod 04/12**: Cloud Run with `/v1/health` and HMAC-signed `/v1/tts` (Google Chirp 3 HD, `eu`), Terraform and GitHub Actions, no service account keys. Xano doesn't call it yet; the page-audio work (012 read-to-me) will. Gateway 004 (private S3 storage and signed links) is live in dev and prod; 005 (batches and worker) is live in dev (first clean book 17/12: 13/13 images in 79 s, $1.31).
- **App repo:** everything on `main`, constitution 1.7.1 (`STORY_NOT_READY` covers ordering, reading progress and favourites; copy.md and typed-client rules), Node 22.23.5, pnpm, CI required. Feature screens: Characters (008), profiles and PIN (009), approvals (010), sign-up (010b), make a story (011). Jest 41 suites, 226 tests.
- **Agents:** Claude Project knowledge auto-syncs from the vault; Cursor writes raw session notes; Xano's agent reads a locked AGENTS.md ([[agent-context-sync]]). Daily pipeline 17:40 weekdays, weekly check Mondays ([[knowledge-architecture]] §10).

## Launch plan

Public UK release on the App Store **and Google Play**, full V1 including subscriptions (Free and Creator via RevenueCat), targeted for **late January 2027** ([[move-v1-public-launch-to-late-january]]). Estimate 40–61 working days; the velocity checkpoint after Slice 100 decides whether an earlier closed beta is worth it ([[roadmap]] §2–3). Image pipeline milestone MI runs in parallel and goes live before launch ([[PRD-Image-Pipeline]]).

## Next

1. **Text models to `gpt-6-luna`** as soon as possible, all records together with strict structured outputs ([[move-all-text-model-records-to-gpt-6-luna-together]]; tests in [[IP-03-replace-text-and-voice-models]]).
2. **M5 Bookshelf and e-reader (012):** micro-PRD and backend prep from [[PRD-E-Reader]], then speckit, one phone pass at the end.
3. **MI in parallel:** IP-09 image side, then Xano Session A; the page-audio work calls `/v1/tts`.
4. Expo SDK 58 patch alignment (`expo install --fix`) with the next development build (RS-2026-12-04-05).
- Snags for a later polish pass: S-003, S-014, S-032 to S-040, S-064, S-069 ([[snags]]).

### Priority to launch

This orders existing milestones and speckit numbers only; the [[roadmap]] milestone list and numbering stay as they are. Reason: remaining estimates (about 25–39 days plus Kyle's MI time) exceed the working days left before late January.

- **Tier 1, must ship, no fallback:** M8 entitlements and in-app purchase (with the trial-only proposal there is no Free tier to fall back on, [[launch-with-a-creator-trial-only-and-pay-influencers-on-store-proceeds]]); M7 account closing and sign out of all devices (App Store 5.1.1(v)), the rest of M7 minimal; M5 / 012 bookshelf and reader; M9 launch hardening; M10 submission.
- **Tier 2, core with a fallback:** MI (005, then Session A; fallback: launch on the OpenAI image record, Option B); M6 / 013 store (fallback: digital-only at launch, print shortly after).
- **Tier 3, cut or shrink if January is tight:** M6a / 014 AI character creation (the 008 form already creates characters); M8a rewards (largely redundant if every user gets the Creator trial); Home dashboard (minimal or none); M7 onboarding walkthrough and alerts inbox (minimal).
- **Order:** now to 22/12, 004, 005 and Session A first, then 012 (Kyle 14/12: 012's spec and remaining backend wait until 004 has shipped); January, M8 first, then M7 account closing, M6, M9, M10; Tier 3 only if time allows.

Handover for a new chat: the latest note in `_raw/Chat Sessions/` (or `Sessions/` once the pipeline has run). Launch tracker (progress, pace, day ratings): https://claude.ai/artifact/XZ79NEg5XQiHphNDhAzs9i, data in `Project/Automation/launch-tracker/`.

## Known risks

- **OpenAI shutdowns:** `gpt-4o-mini` (14/01/2027) still runs every text record except moderation-text (`gpt-5.4-mini`); all move to `gpt-6-luna`. `gpt-4o-mini-tts` (6/01/2027) breaks nothing live; read-aloud uses Google TTS through the gateway.
- **Moderation:** the 19/11 illness-story case still needs a re-check before launch (the four-line Postman check passed 04/12).
- **Schedule is tight:** see the launch tracker's outlook against late January.
- **Not built yet:** entitlements and in-app purchase (the monthly cap stands in until M8), account closing, sign out of all devices, the email-confirmed gate on every create path, backend error reporting, rate limiting on auth and order endpoints, the dev/prod Xano split.
- **Credentials and state:** Xano env `google_serviceAccountKey` is a long-lived Google key to remove and revoke; the gateway's Terraform bootstrap state is only on Kyle's Mac; gateway prod deploys have no reviewer gate (GitHub Team), only the `tomale-ai`, `main`-only check in `promote-prod.yaml` ([[pre-launch-checklist]]).
- **Renovate:** lockfiles now pass CI (pnpmfile replaced by a `package.json` override, 04/12); Expo-managed packages only through `expo install`; Node majors off. Open Renovate PRs: none.
- **Club and an Apple-approved bundle** are V2 ([[v2-backlog]]). **Google Play:** app record and first build still to do ([[pre-launch-checklist]] §5).
- **Apple distribution certificate** renewed 18/11; the next store build asks for new signing.
- **Story generation takes 10–15 minutes** until MI cuts over (target under 3 minutes).
- **User images are public URLs** until Session A switches on (about 22/12); older test images are not migrated ([[merge-session-a-and-cut-over-and-drop-the-image-migration]]).

## Where things are

| Need | Doc |
|---|---|
| Plan and order of work | [[roadmap]] · [[v1-feature-map]] · [[v2-backlog]] · launch tracker (link under Next) |
| Product | `Canonical/prd/` (all approved 29/10) |
| Backend conventions and gotchas | [[backend-xano]] |
| Access rules and endpoint matrix | [[security-model]] |
| Tests | [[test-suite]] |
| Before launch | [[pre-launch-checklist]] |
| Stack and monitoring | [[stack]] · [[observability]] |
| System flows | [[story-creation-flow]] · [[image-generation-flow]] · [[order-fulfilment-flow]] · [[order-cancellation-and-refund-flow]] |
| How we work | [[operating-model]] · [[knowledge-architecture]] · [[agent-context-sync]] |
| Queues | [[repo-sync]] · [[pending-updates]] |
| Live code (read-only) | `Repos/tomale-rn-test/` · `Repos/tomale-xano/` |
