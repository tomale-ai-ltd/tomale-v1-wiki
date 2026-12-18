---
type: living-doc
title: roadmap
project: tomale-rn-v1
status: current
version: "1.10"
date: 2026-10-28
last_verified: 2026-12-18
owner: vault
supersedes:
  - "[[2-build-plan]]"
related:
  - "[[v1-feature-map]]"
  - "[[5-cto-implementation-plan]]"
  - "[[pre-launch-checklist]]"
  - "[[v1-audit]]"
---

# Roadmap to V1

Replaces [[2-build-plan]] (slice order) and the open phases 2–5 of the fractional CTO's [[5-cto-implementation-plan]]. Both originals are archived unchanged. Every outstanding CTO task is listed by its original number in §5 and placed in a milestone below, tagged **CTO #n**.

**Target:** public App Store release in the UK of the full V1, **late January 2027** (moved from the end of November on 28/10, [[move-v1-public-launch-to-late-january]]). Google Play at the same time (confirmed 29/10).

## 1. Where we are

Current state, next steps and risks: [[CURRENT]]. Progress, actual days and pace: the launch tracker (`Project/Automation/launch-tracker/`), which replaced the velocity log here on 04/12 ([[own-each-fact-once-and-close-each-slice-with-one-batch]]).

## 2. Feasibility of the end-of-November date

The estimates are rough: one person working with Cursor agents, in working days. The milestones in §4 add up to about **37–56 days** without AI character creation (**40–61 days** with it, added to V1 on 29/10). From 29/10 to a submission around 23/11 (leaving about a week for App Store review and one rejection round), there are roughly **20–25 working days**.

**Image pipeline (24/11):** milestone MI adds about 9 Kyle-days (Xano sessions, reviews, tests) to the 40–61-day estimate. Re-check the January date at the next velocity checkpoint.

**The full V1 does not fit by the end of November.** The largest items are story creation (M4) and entitlements with in-app purchase (M8). Apple requires in-app purchase for digital subscriptions, so it can't be Stripe. Printed books are physical goods and can keep using Stripe.

## 3. Options

> **Decided 28/10: option A** ([[move-v1-public-launch-to-late-january]]). Public UK release of the full V1 targeted for late January 2027. Velocity checkpoint after M2 (Slice 100): if actual effort runs at roughly 60% of the estimates or less, an earlier closed beta (option B) is reconsidered. Actual days per milestone are in the launch tracker.

| Option | What ships by end of November | Then | Risk |
|---|---|---|---|
| **A. Move the date** | Nothing public | Full V1 (M0–M10), public launch about late January 2027 (after Apple's holiday slowdown) | Lowest delivery risk; two more months without users |
| **B. Closed beta, then launch (recommended)** | A TestFlight beta with M0–M7 and the M9 essentials. A simple server-side generation cap replaces the full entitlement system. Books are sold through Stripe. | Subscriptions (M8) and the public release in January | Medium. The beta produces the stories-created-to-books-ordered data needed to price subscriptions ([[gate-image-generation-with-entitlements-at-story-creation]]) |
| **C. Public launch without subscriptions** | M0–M7, M9 and M10 public, with a simple generation cap and books through Stripe, so no in-app purchase is needed | Subscriptions added later | High. About 30+ days of work in about 22, so it needs cuts: card-guided story creation instead of free chat, a minimal onboarding, no reading progress |

The simple cap (for example N stories per account, checked in one backend function where stories and image jobs are created) is the first step of the entitlement gate, not throwaway work. M8 replaces the fixed number with plan-based entitlements. Slice 200 handles a "limit reached" error code from day one, so either can be added without UI rework.

## 4. Milestones (build order)

Dependency order follows the original build plan: foundations → characters → story creation → bookshelf → store → AI character creation. New milestones fill the gaps the plan didn't cover (profiles, parental controls, account, entitlements, launch). Each slice starts with its backend prep.

### M0. Finish the knowledge restructure (about 1 day)
**Done 30/10** (B8–B12, [[knowledge-architecture]] §13).

### M1. App foundations rework (4–5 days; was 2–3 before the SDK upgrade)
**Done 06/11**: PRs A–D (tooling and CI, Expo SDK 58, `app.config.js` and gluestack v5, session handling 007) ([[split-m1-into-four-ordered-cursor-prs]]).

### M1a. Design system and Characters design (1–2 days, before M2)
**Done 12/11**: design system and Characters mock-ups applied through the 008 kit ([[build-ui-from-a-component-kit-with-a-screenshot-loop]]).

### M2. Characters, Slice 100 / speckit 008 (3–4 days)
**Done 12/11** (PR #27, #28) ([[PRD-Characters]]).

### M3. Profiles and parental controls, speckit 009 (profiles and PIN) and 010 (approvals) (4–6 days)
**Done 20/11** (009 PR #31, 010 PR #32; snag polish PR #33 on 23/11) ([[PRD-Profiles]], [[PRD-Parental-Oversight-Content-Approval]]).

### M3a. Sign-up, sign-in and confirm email, speckit 010b (2–3 days)
**Done 24/11** (PR #34, `05f27b1`) ([[010b-auth-signup-micro-prd]]). The server-side email-confirmed gate on every create path is a launch item ([[pre-launch-checklist]] §1).

### M4. Story creation, Slice 200 / speckit 011 (7–10 days)
**Done 04/12** (PR #41, `c98296e`) ([[011-story-creation-micro-prd]], [[PRD-Chatbot-Story-Conversations]]). The "limit reached" error is the simple monthly cap in Xano until M8.

### M5. Bookshelf and e-reader, Slice 300 / speckit 012 (7–8 days)
**Status:** backend R0–R13 published 09–10/12; app spec next. The estimate is 5–6 days plus tap to hear a highlighted word in phonics stories (Kyle 14/12, R14); sounding out sound by sound is V2. 012's spec and remaining backend wait until the 004 image gateway work has shipped (Kyle 14/12).
- Prep (after the 011 repo-sync batch): 012 micro-PRD and backend prep list from [[PRD-E-Reader]]; the story detail gets the "Sounds in this story" section from the 011 cover (1106); read-to-me narration comes from the page-audio job executor calling the gateway's `/v1/tts`, not `create_tts_audio`.
- 301 bookshelf, 302 e-reader (cover, pager, read-to-me). 303 reading progress on the server per profile (Kyle 08/12, [[store-reading-progress-on-the-server-per-profile]]) ([[drop-library-and-pdf-download-from-v1]]).
- Also in the slice: show the sounds, Bookshelf search and favourites, and the account country row on sign-up.
- Child locked state for stories awaiting approval.

### M5h. Home dashboard (estimate when specified)
- Home dashboard ([[PRD-Home-Dashboard]]) once Bookshelf and Characters exist (Kyle 08/12: out of 012 while the PRD is a stub).

### M6. Store, Slice 400 / speckit 013 (4–6 days)
- 401 index, 402 checkout with the e-reader preview ([[use-e-reader-preview-before-order-payment]]) and the in-app browser return ([[return-from-stripe-checkout-via-in-app-browser-sheet]]), 403 order history and tracking, 404 failure/retry and cancel within the 30-minute window.

### M6a. AI character creation, Slice 500 / expected speckit 014 (3–5 days)
- **In V1 (Kyle, 29/10, [[include-ai-character-creation-in-v1]]).** 501 chatbot create-character, reusing the chat UI from M4 and the `conversations` endpoints ([[PRD-Chatbot-Create-Character]]).
- Backend: `character-chat` prompt record and the character message handler.
- 502 voice input stays behind a feature flag and is the first thing cut if the date is at risk.

### M7. Account, onboarding, notifications (3–4 days)
- Settings and preferences, onboarding walkthrough, alerts inbox.
- **Account closing** (App Store guideline 5.1.1(v)): close with a 30-day reopen window, then a scheduled purge (backend B1–B5 and the app slice in [[account-closing-micro-prd]]). The purge also removes accounts never confirmed after 7 days.
- **Sign out of all devices** in Settings (parent only, behind the PIN), on the shared revoke function ([[pre-launch-checklist]] §1).

### M8. Entitlements and subscriptions (6–10 days)
- Backend: entitlement gate before story and image-job creation, usage counters, `GET /me/entitlements`, subscription state ([[PRD-Subscription-Entitlement-System]]).
- In-app purchase (Apple and Google) through RevenueCat: the subscription mirror, sync endpoint, RevenueCat webhook and daily reconciliation ([[use-revenuecat-for-in-app-subscriptions]]). Stripe subscriptions are V2 with Club.
- Locked theme and art-style tiles are shown from 011 (`plan_level`); M8 makes the plans purchasable and replaces `story_monthly_limit` with plan limits ([[return-full-artwork-catalogue-with-locked-tiles]]).

### M8a. Rewards: onboarding tasks (estimate when specified)
- First-month onboarding tasks with rewards (book discount via Stripe, Creator trial via RevenueCat), after M6 and M8 ([[split-rewards-into-celebrations-and-onboarding-tasks]], [[PRD-Rewards-Onboarding-Tasks]]). Child celebrations and badges land with each creation flow (M2, M4, M6a).
- **Re-check the January date** once Home and rewards are estimated.

### M9. Launch hardening (4–6 days)
- Dev/prod Xano branches with suffixed env vars, and a dev → prod promotion run once end to end (**CTO #10, #11, #12**; [[use-xano-branches-for-dev-and-prod]]).
- Backend error reporting to Sentry and email alerting (**CTO #15** as elevated, **#17**; [[elevate-backend-observability-to-launch-requirement]]).
- Everything on [[pre-launch-checklist]]: rate limiting (CTO §4.1; AI story calls are limited to 20 an hour per account since 011, and magic links to one a minute; auth, order and other generation endpoints remain), the hidden-fields sweep (CTO §4.6), request history off on auth endpoints, stray `422` messages, Stripe live keys, HPBC live SKU, MFA on all services (**CTO #13**, remainder).
- User images (CTO §2.9, [[migrate-image-storage-to-aws-s3-signed-urls]]): signed from the MI cut-over; older images are not migrated. Chosen test-account stories are regenerated through the gateway instead.

### MI. Image pipeline on GCP + AWS credits (runs in parallel; about 28 days of effort, about 9 of them Kyle's)
- Session 0 done 24/11: image models on `gpt-image-2.6-flare` ([[image-pipeline-session-0-brief]]).
- Gates: G0 child-image policy passed 26/11; G1 model bake-off passed conditionally 02/12 with `gemini-flash-eu-styled` (styled portrait per art style; stray-text and extra-limb check → IP-09; Pastel chalk prompt → IP-11; IP-07 done); G2 (load, chaos, security review, printed proof, rollback drill) remains the launch gate, run on the live setup by about 13/01. Xano Session A (about 18–22/12) includes the cut-over; there is no Session B ([[merge-session-a-and-cut-over-and-drop-the-image-migration]]).
- Character pictures move to the gateway before launch, after Session A, with a light G3 check ([[move-character-pictures-to-the-gateway-before-launch]]).
- **Early slice (speckit 003) live in dev and prod 04/12:** Terraform bootstrap and dev/prod stacks, Cloud Run gateway with `GET /v1/health` and HMAC-signed `POST /v1/tts` (Google Chirp 3 HD, `eu`), merge-to-main dev deploys and a manual prod promote ([[read-stories-aloud-with-google-tts-through-the-gateway]]). It covers the TTS part of IP-03 and the first parts of IP-08 and IP-09. Next: IP-09 image routes and worker, then Session A.
- Also replaces `gpt-4o-mini` (14/01/2027) with `gpt-6-luna` in Xano for every text record, with strict structured outputs, as soon as possible ([[move-all-text-model-records-to-gpt-6-luna-together]]), and `gpt-4o-mini-tts` (6/01/2027) with Google TTS through the gateway (nothing live used it) ([[IP-03-replace-text-and-voice-models]]).
- The app contract doesn't change, so app milestones continue unchanged.

### M10. Store submission (2–3 days, plus review)
App Store Connect listing, privacy policy and nutrition labels, age rating and category, screenshots, TestFlight round, submission. Google Play listing, data safety form, internal testing track and submission at the same time.

### Later
502 voice input for character creation, if it doesn't make M6a. Everything else deferred is in [[v2-backlog]].

## 5. CTO implementation plan: outstanding tasks

From [[5-cto-implementation-plan]] (archived). Phase 1 (#1–#9) was signed off on 23/10.

| CTO # | Task                                                              | Status (28/10)                                                                                                                | Where                      |
| ----- | ----------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- | -------------------------- |
| 10    | Create dev + prod environments                                    | Not done. Now dev/prod Xano branches ([[use-xano-branches-for-dev-and-prod]])                                                 | M9                         |
| 11    | Separate API keys and services per environment                    | Partly done (`test_mode` drives Stripe and HPBC; suffixed env vars)                                                           | M9                         |
| 12    | Manual dev → prod promotion flow                                  | Defined in [[knowledge-architecture]] §9, not yet exercised                                                                   | M9                         |
| 13    | MFA on all critical services                                      | Xano done; GitHub, Stripe, Resend, AWS and OpenAI to confirm                                                                  | M9                         |
| 14    | Secrets in environment variables                                  | Done                                                                                                                          | —                          |
| 15    | Sentry (frontend minimum)                                         | Frontend done (004). Elevated: backend reporting is now a launch requirement                                                  | M1 (context), M9 (backend) |
| 16    | user id + profile id in logs and events                           | Not done                                                                                                                      | M1                         |
| 17    | Basic error alerting (email)                                      | Not done                                                                                                                      | M9                         |
| 18    | Gitleaks in CI                                                    | Repo scanned once (B0, 24/10); not yet in CI                                                                                  | M1                         |
| 19    | Initial secret scan and key rotation                              | Done (B0 scan; LLM-wiki keys, HPBC token and docs token rotated)                                                              | —                          |
| 20    | Dependency audit                                                  | **Done 30/10**: `pnpm audit` (high) in CI, five documented exceptions (repo-sync RS-2026-10-24-03)                            | —                          |
| 21    | Semgrep (SAST, high only)                                         | Not done                                                                                                                      | M1                         |
| 22    | CI blocking for merges                                            | Partly: `main` needs a PR (ruleset); CI now green on pnpm and runs on wip PRs; make the CI check required on `main` at B12    | B12 / M1                   |
| 23–26 | Map journeys; auth, story/ownership, moderation and payment tests | Backend journeys covered by Postman `_tests` ([[test-suite]]); the moderation/approval journey covered by folder 7 (17/11); frontend tests outstanding | M3, then per slice         |
| 27    | Migrate to pnpm                                                   | **Done 30/10** (B10, PR #12)                                                                                                  | —                          |
| 28    | Naming conventions across the schema                              | Closed: `users_id` ratified ([[ratify-users-id-as-ownership-field-standard]])                                                 | —                          |
| 29    | Join tables for child visibility                                  | Not for V1: single `user_profiles_id` per story ([[per-child-story-visibility]]); revisit with sharing                        | Post-V1                    |

Requirements outside the phase tables that are still open: rate limiting (§4.1), sensitive data flagging and the hidden-fields sweep (§4.6), signed URLs for files (§2.9), Sentry context and backend event logging (§8.2, §8.4), and the dependency policy (§5.4–5.5, applied from M1). Each is placed in M1 or M9 above.

## 6. Background track: image pipeline off Xano

Raised by Kyle on 28/10. The goal is **cost**, not only speed: moving generation off Xano onto AWS (Bedrock and/or a queue-based worker) so most post-launch running costs can be covered by credits, and early revenue goes into marketing. It builds on [[defer-image-pipeline-throughput-to-phase-2]] and pairs naturally with S3 signed URLs ([[migrate-image-storage-to-aws-s3-signed-urls]]): images generated on AWS can land in S3 directly.

- **Inputs (Kyle, 28/10):** £25k GCP and £10k AWS credits (confirmed 24/11: AWS £10k from AWS Activate, GCP £25k from Google for Startups, nothing spent), both expiring 30/06/2027 (about five months after launch). Character consistency across pages is already a problem with `gpt-image-1.5`. Preferred shape: storage on AWS, images from Google models, keeping the Xano orchestrator → worker tick → executor cycle with new `data_models` records and minimal infrastructure.
- **Answered by the 24/11 research ([[image-pipeline-research-2026-11]]): Imagen, Nova Canvas and Titan are gone and SDXL is deprecated; the lines below are kept as background.**
- **Working assumption to test (answered):** Google's image models (Gemini image, Imagen) are API-only on Vertex AI, not models you can host on your own VMs, so credits apply when Vertex is called and billed on GCP. The simplest version then needs no VMs: the Xano executors call Vertex AI instead of OpenAI, and write images to S3. Throughput stays Xano-bound until a later step moves the executor to Cloud Run or Lambda.
- **Now (background, off the critical path):** a research note covering cost per story today vs on Vertex; which Vertex models handle character consistency (multi-image reference input); whether the credit terms cover Vertex AI; Vertex auth from Xano (a service-account token signed with RS256); S3 uploads and signed URLs from Xano (note: Xano already authenticates to Google Cloud with a service account and uploads to a GCS bucket in `create_tts_audio`, so Google-side storage is also an option); and what happens to costs after June 2027. Added by Kyle, 28/10:
  - **Other credit-eligible models:** on Vertex AI, Imagen, Gemini image and the open models in Model Garden (e.g. FLUX, SDXL) deployed to Vertex endpoints; on Bedrock, the Stability and Amazon image models currently offered (check what's still available).
  - **Concurrency and speed:** several GPU workers in parallel (GCP or AWS), scale-to-zero vs always-on (idle GPUs burn credits), cold starts. The real limit today is Xano dispatching one job at a time, so parallel workers need a hand-off: Xano queues the job externally and the worker posts the result back to a webhook, like the HPBC callbacks.
  - **LoRA pipelines:** start from the **SDXL + LoRA + IP-Adapter pipeline in the CfI "Boosting Fathers' Engagement" application** (`Project/Research/Research Proposals/CFI Boosting Fathers Engagement/`: project plan, cost model and draft). It covers LoRA training per art style on SageMaker, IP-Adapter for character conditioning, and evaluation against a golden dataset for multi-character bleed. Earlier background, imported 28/10: [[bedrock-image-migration-plan-2026-04]] (Bedrock → self-hosted ComfyUI on GPU for LoRA → two-stage img2img, with a cost model) and [[latent-preserving-regeneration-2026-05]]. Product idea on record: trained per-character LoRAs as a premium upsell.
- **Decided 24/11 (Kyle): build before launch**, in parallel with the app milestones. Scope in [[PRD-Image-Pipeline]], tasks and gates in [[image-pipeline-plan]], research in [[image-pipeline-research-2026-11]].
- **Contract to keep:** `image_jobs` stays the interface. The app and story flow shouldn't change whichever side runs the work.

## 7. After V1

Push notifications, Universal Links, story sharing, the public library, AI character creation if it isn't in V1, phonics highlighting in the reader and a Papermill phonics page (V1 has the prompt-only phonics focus from 011; [[v2-backlog]]).
