---
type: living-doc
title: CURRENT
project: tomale-rn-v1
status: current
version: 2.8
date: 2026-10-24
last_verified: 2026-12-04
owner: vault
related:
  - "[[roadmap]]"
  - "[[v1-feature-map]]"
  - "[[knowledge-architecture]]"
---

# CURRENT: where Tomale V1 stands

Start here. One page, updated whenever the phase or the next step changes. Last updated 04/12/2026.

## Now

- **Phase:** M4 Make a story **done**: speckit 011 merged 04/12 (PR #41, main `c98296e`) after four phone passes. Guided story chat (idea or Give me ideas / Surprise me, suggested characters and theme, art style, optional phonics, Make my story), server-side idea moderation with the safe-message sheet, the monthly cap and Limit sheet, Stories to finish, a being-made card, ready toast and cover page. Child-facing words follow `specs/011-story-creation/copy.md`, which wins over spec wording. M1–M3 and M3a done by 24/11.
- **Backend:** Phase 1 signed off 23/10. 011 added the story-creation endpoints, the server-written conversation log, idea moderation with strikes and safeguarding alerts, a cap of 4 stories a calendar month (`test_mode` exempt) until M8, and 20 AI calls an hour per account. `GET /auth/me` returns `plan_level` and `subscription_active`. Postman 394/394 on 03/12 ([[test-suite]]); rules in [[backend-xano]].
- **Image pipeline (MI):** G1 passed conditionally 02/12 (`gemini-flash-eu-styled`; conditions in [[PRD-Image-Pipeline]] §6). Gateway early slice (speckit 003) **live in dev and prod 04/12**: Cloud Run with `/v1/health` and HMAC-signed `/v1/tts` (Google Chirp 3 HD, `eu`), Terraform and GitHub Actions, no service account keys. Xano doesn't call it yet; the page-audio work (012 read-to-me) will.
- **App repo:** everything on `main`, constitution 1.6.4, Node 22, pnpm, CI required. Feature screens: Characters (008), profiles and PIN (009), approvals (010), sign-up (010b), make a story (011). Jest 40 suites, 206 tests.
- **Agents:** Claude Project knowledge auto-syncs from the vault; Cursor writes raw session notes; Xano's agent reads a locked AGENTS.md ([[agent-context-sync]]). Daily pipeline 17:40 weekdays, weekly check Mondays ([[knowledge-architecture]] §10).

## Launch plan

Public UK release on the App Store **and Google Play**, full V1 including subscriptions (Free and Creator via RevenueCat), targeted for **late January 2027** ([[move-v1-public-launch-to-late-january]]). Estimate 40–61 working days; the velocity checkpoint after Slice 100 decides whether an earlier closed beta is worth it ([[roadmap]] §2–3). Image pipeline milestone MI runs in parallel and goes live before launch ([[PRD-Image-Pipeline]]).

## Next

1. **Repo-sync batch** before 012: the 011 constitution PATCH (`STORY_NOT_READY`, copy rule, typed client), `tomale-api.mdc`, regenerated OpenAPI and data model, RS-2026-12-01-01 and RS-2026-12-03-01 ([[repo-sync]]).
2. **Text models to `gpt-6-luna`** as soon as possible, all records together with strict structured outputs ([[move-all-text-model-records-to-gpt-6-luna-together]]; tests in [[IP-03-replace-text-and-voice-models]]).
3. **M5 Bookshelf and e-reader (012):** micro-PRD and backend prep from [[PRD-E-Reader]], then speckit, one phone pass at the end.
4. **MI in parallel:** IP-09 image side, then Xano Session A; the page-audio work calls `/v1/tts`.
- Snags for a later polish pass: S-003, S-014, S-032 to S-040, S-064, S-069 ([[snags]]).

Handover for a new chat: the latest note in `_raw/Chat Sessions/` (or `Sessions/` once the pipeline has run). Launch tracker (progress, pace, day ratings): https://claude.ai/artifact/XZ79NEg5XQiHphNDhAzs9i, data in `Project/Automation/launch-tracker/`.

## Known risks

- **OpenAI shutdowns:** `gpt-4o-mini` (14/01/2027) still runs every text record except moderation-text (`gpt-5.4-mini`); all move to `gpt-6-luna`. `gpt-4o-mini-tts` (6/01/2027) breaks nothing live; read-aloud uses Google TTS through the gateway.
- **Moderation:** the 19/11 illness-story case still needs a re-check before launch (the four-line Postman check passed 04/12).
- **Schedule is tight:** see the launch tracker's outlook against late January.
- **Not built yet:** entitlements and in-app purchase (the monthly cap stands in until M8), account closing, sign out of all devices, the email-confirmed gate on every create path, backend error reporting, rate limiting on auth and order endpoints, the dev/prod Xano split.
- **Credentials and state:** Xano env `google_serviceAccountKey` is a long-lived Google key to remove and revoke; the gateway's Terraform bootstrap state is only on Kyle's Mac; gateway prod deploys have no reviewer gate (GitHub Team), only the `tomale-ai`, `main`-only check in `promote-prod.yaml` ([[pre-launch-checklist]]).
- **Renovate PRs:** #35 (Node 22.23.5, green) to merge; #36–#39 failing CI (#39 is node-forge 1.4.4; we pin 1.4.3); #40 (Node 26) is a deliberate decision.
- **Club and an Apple-approved bundle** are V2 ([[v2-backlog]]). **Google Play:** app record and first build still to do ([[pre-launch-checklist]] §5).
- **Apple distribution certificate** renewed 18/11; the next store build asks for new signing.
- **Story generation takes 10–15 minutes** until MI cuts over (target under 3 minutes).
- **User images are public URLs** until the MI cut-over (new images signed) and the M9 migration (older ones).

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
