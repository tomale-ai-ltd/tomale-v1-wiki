---
type: living-doc
title: security-model
project: tomale-rn-v1
status: current
version: 2.3
date: 2026-10-28
last_verified: 2026-12-18
owner: vault
related:
  - "[[backend-xano]]"
  - "[[pre-launch-checklist]]"
  - "[[roadmap]]"
  - "[[endpoint-matrix]]"
---

# API security model

How the Xano API is protected, and what every endpoint does about access. Renamed from `6-api-security-model` in B8. The old table-by-table matrix (last edited 07/05/2026) is replaced by the endpoint matrix in §3, generated from the published code. The old version is in git history.

## 1. Rules every endpoint follows

1. **Default deny.** Every `app` endpoint requires a signed-in user (`auth = "users"`) except the auth flow itself. Webhooks have no user auth but verify the caller in the stack.
2. **Identity comes from the token, never from inputs.** Ownership is checked against `$auth.id`; profile context comes from `$auth.extras.active_profile` ([[carry-active-profile-in-token-extras]], [[fail-closed-active-profile-resolution]]).
3. **Ownership field:** `users_id` ([[ratify-users-id-as-ownership-field-standard]]). Parent checks are strict (`is_child === false`; a null is treated as a child) since 11/11. Story visibility has one definition, the function `stories/visible_story_ids` (used for character story counts); `GET /instant_stories` keeps an identical rule (Done stories only, never deleted or safeguarding ones, since 03/12); the list also returns `user_profiles_id` for parents (B6). Stories are also scoped to the creating profile ([[per-child-story-visibility]]); characters are shared across the household, with delete and archive limited to parent profiles ([[share-characters-across-the-household]]).
4. **Fail closed.** Preconditions reject anything not explicitly allowed; another user's record returns `notfound`.
5. **Errors:** 400 (`inputerror`) with a `code` in the payload (e.g. `STORY_AWAITING_APPROVAL`, `ORDER_NOT_PAYABLE`, `CANNOT_DELETE_ACTIVE`). Xano has no 422.
6. **Webhooks:** verify (Stripe signature, HPBC bearer token) → ingest → dedup → complete ([[adopt-unique-index-dedup-for-webhook-ingest]], [[authenticate-hpbc-webhooks-with-shared-secret-bearer-token]]).
7. **Inputs:** explicit allowlists, no `dblink` ([[replace-dblink-inputs-with-explicit-allowlists]]); no input named after a column it writes ([[avoid-column-named-function-inputs-in-xano]]); test switches optional ([[make-simulate-test-switch-inputs-optional]]).
8. **Outputs:** explicit `output` lists on user records. `users.password` is never returned. The hidden-fields sweep is a pre-launch item (§5).
9. **Internal work stays internal.** Workers, executors, email and fulfilment run as functions and background tasks, not endpoints. Their logs hold small status fields only, never keys or payloads ([[log-only-small-status-fields-in-executor-runs]], [[disable-request-history-on-credential-functions]]).
10. **No agent access to Xano.** Agents read the read-only GitHub mirror; only Kyle publishes ([[keep-agents-out-of-xano-no-mcp]]).
11. **Story chats are a server-written record.** Only `story/log_event` writes `chat_messages`; every free-text idea is moderated at `POST /instant_stories/{id}/idea` and only changes through it. A safeguarding outcome is shown only to the creating profile as `{id, status, blocked_kind}` (parents get 404), keeps no `blocked_reason` on the story, sends an internal review email and never alerts the parent automatically. Three refusals in 30 days flag the account ([[log-story-chats-on-the-server-with-a-safeguarding-outcome]]).
12. **Plan locks are enforced on the server.** The app hides themes and styles above `user.plan_level`, but page_text, `/idea`, `/ideas` and `/surprise` check `plan_level` themselves. The monthly cap (`ENTITLEMENT_LIMIT_REACHED`) and the AI rate limit (`RATE_LIMITED`, 429) are server-side.
13. **The image gateway** (`tomale-image-gateway`, Cloud Run in `tomale-image-dev` / `tomale-image-prod`) is public through `invoker_iam_disabled = true` (Domain Restricted Sharing stays on; no `allUsers` binding) and authenticates every call except `GET /v1/health` with HMAC-SHA256 over `timestamp.body` (5-minute window, body size checked first, secret in Secret Manager, fails closed while missing). Workload Identity Federation for deploys; no service account keys anywhere. Story text is never logged (length and hash only). Prod deploys are a manual promote of the dev-tested digest, allowed only for `tomale-ai` from `main` (GitHub Team can't require reviewers) (ADR-010 in the gateway repo, [[use-no-service-account-keys-on-gcp]]).
14. **User files are private.** They live in private S3 and are reached only through expiring CloudFront signed links (one hour; print PDFs several days, created at submission). No service holds AWS or GCP keys (the gateway uses STS, Xano uses presigned upload links) ([[store-all-user-files-privately-with-signed-links]]).
15. **Reading data about a child is minimal.** Reading progress and reading time are kept per profile on the server, with no per-page timings, never shown in the app for now, named in the Privacy Notice and deleted by the account purge ([[store-reading-progress-on-the-server-per-profile]]).

## 2. Scope types

| Scope | Meaning |
|---|---|
| Public (auth flow) | No token: sign-up, login, magic link, refresh, password reset, email verification |
| Owner (`$auth.id`) | Signed in; only the caller's own records (household for profile endpoints) |
| Owner + active profile | As Owner, and also filtered or checked by the active profile (child visibility) |
| Reference | Signed in; shared catalogue data (themes, art styles, activities, facts, products, shipping options, phonics) |
| Webhook | No user; the caller is verified in the stack |
| Disabled | Exists but `external_access = false` |

## 3. Endpoint matrix

Generated from the Xano mirror on every pipeline run: [[endpoint-matrix]] (as fresh as the last mirror pull). It shows method, path, auth, inferred scope, request history, hidden-fields-off counts, `dblink` inputs and endpoints that append to `chat_messages`. Endpoint-specific rules that the matrix can't show: PIN on any switch into a parent profile (5 tries, then locked; unlock by emailed link); a child gets only redacted `{id, title, approval_state, created_at}` cards for stories awaiting approval and 404 on the story; approve and reject are parent only; alerts are filtered by audience; deleting a profile moves its stories to the primary profile; orders need a Done story (`STORY_NOT_READY`) that isn't awaiting approval; deleting a finished story is parent-only, a child may delete only their own Draft, and safeguarding stories are never deleted through the app (refusals carry `payload.code`, `STORY_NOT_FOUND`, never a plain string; [[let-only-parents-delete-finished-stories]]); a story's favourite flag is household-wide, like characters'.

## 4. Tables

Exposure by table follows the domains in the generated [[Repos/tomale-rn-test/memory/data-model|data-model]]:

| Domain | Tables | Exposure |
|---|---|---|
| Core content | `characters`, `conversations`, `instant_stories`, `instant_story_characters`, `instant_story_pages` | Owner (+ profile for stories); pages and character links only inside story responses |
| Content configuration | `artwork_style`, `themes`, `data_models` | Reference read; `data_models` internal |
| AI and processing pipeline | `executor_runs`, `image_jobs`, `pdf_jobs`, `token_usage` | Internal only |
| Commerce and orders | `store_orders`, `store_order_updates`, `products`, `shipping_options`, `audit_store_orders` | Orders owner-scoped (updates embedded); products and shipping are reference; the audit table is internal and temporary ([[add-temporary-audit-trigger-on-store-orders]]) |
| Billing and subscriptions | `subscriptions`, `transactions`, `transaction_webhook_events` | `subscriptions` owner read; the rest internal ([[split-webhook-ingress-log-from-money-transactions]]) |
| Users and accounts | `users`, `user_profiles`, `user_alerts`, `user_sessions`, `user_logs`, `user_activities` | `users`, profiles and alerts owner-scoped; sessions, logs and activities internal |
| Moderation and safety | `moderation_flags`, `blocked_terms` | Internal |
| Phonics | 7 `phonics_*` tables | Reference, through two nested read endpoints only |
| Locale and misc | `activities`, `fact`, `locale_data`, `support_requests` | `activities` and `fact` reference; the rest internal (`support_requests` replaced by a mailto) |

## 5. Open items before launch

All tracked on [[pre-launch-checklist]] §1 (including the hidden-fields sweep, rate limiting on auth and order endpoints, request history on auth endpoints, deleting `conversations/{id}/message`, `POST /conversations` explicit inputs, account deletion, signed URLs, the dev/prod split, removing `google_serviceAccountKey`).

## 6. Phase 1 close-out (2026-10-23)

**Status:** Phase 1 signed off on 2026-10-23, after the final `_tests` regression run (86/86).

> The table-by-table matrix this section used to sit above has been replaced by §3 (28/10).

Per [[5-cto-implementation-plan]], Phase 1 items 5–9 closed on 2026-07-16 and items 1–4 on 2026-10-14.

### What was hardened, by area

- **Auth:** magic-link login; JWE tokens (1 hour) carrying `active_profile` extras; `select_profile`; refresh with rotation, hashed refresh tokens and 401 `invalid_refresh_token`; `auth/logout` (06/11) sets the session `revoked` and `auth/refresh` accepts only `active` sessions (the 1-hour access token can't be revoked and lapses on its own); `auth/signup` writes `test_mode: false` (06/11); `verify_email` through the Squarespace intermediary. `auth/login` returns a single generic "Invalid Credentials." for an unknown user or a wrong password. Parental PIN on every switch into a parent profile, locked after 5 wrong attempts, unlocked only by an emailed link (`purpose: reset_pin`). App side (010, 19/11): returning to the foreground can raise the profile picker but never lower it; only entering through the PIN opens a parent profile. The cold-start picker is decided once per sign-in, so a refreshed or replacement token does not raise it again ([[keep-pin-gate-closed-when-app-returns-to-foreground]]; fixes a PIN bypass where a brief background, such as the share sheet, dropped the picker over a parent token); `auth/reset_password` deleted 12/11 (it never checked the emailed code and returned the user record).
- **Users and profiles:** `PATCH /users/me` (boolean preferences folded in), `complete_onboarding`, the image endpoint. `user_profiles` is one table with `is_child` and `is_primary`: parent-only create and delete, household scope, soft delete, profanity list plus AI moderation.
- **Stories and characters:** owner-scoped `instant_stories` with per-child visibility and the moderation and parental-approval flags. `conversations/{id}/message` and `API/character_edit` take explicit input lists, no `dblink` (2026-10-23).
- **System:** activities, `artwork_style`, `fact/random` (with an `is_child` gate), themes; phonics reduced to two nested read endpoints.
- **Engagement:** `user_alerts`, an account-level inbox with an audience (`all`, `parents`, or one `profile`): list, get, mark read and `PATCH /users/user_alerts/mark-all-read` only see or touch rows visible to the active profile (17/11). Creation is internal (`notifications/create_user_alert`, explicit inputs).
- **Commerce:**
  - `store_orders` owned through `$auth.id`; a 30-minute self-service cancel window with automatic refund; ordering blocked while a story awaits parental approval (`STORY_AWAITING_APPROVAL`); money stored in integer pence.
  - `stripe/create_checkout_session`: owner-scoped; never returns the raw Stripe response; checks the Stripe total against Xano prices; parental-approval gate; order-status guard (`ORDER_NOT_PAYABLE`).
  - `check_order_paid` authenticated and owner-scoped.
- **Subscriptions group:** completed under Phase 1 items 1–9.
- **Integrations (`webhooks` group):**
  - Stripe: signature validated; idempotent through a unique `provider_payment_id`; refund events handled.
  - HPBC callbacks: bearer-token auth; ingest, dedup and complete pattern; status changes only move forward.
  - Resend email functions are internal only.
- **Removed or locked down:**
  - endpoints for `instant_story_reviews`, `user_activities` and `support_requests`
  - `/model`
  - `/hpbc/webhook_order_submission`
  - `/admin/upload/image`: external access disabled
- **Pipelines and logging:**
  - executor runs found by id
  - `executor_runs` logs only small status fields
  - no API keys or base64 payloads in run logs (the leaked OpenAI key was rotated)

### Patterns every endpoint follows

- Ownership is checked against `$auth.id`; profile context comes from `$auth.extras.active_profile`, never from inputs.
- Preconditions fail closed. Another user's record returns `notfound`.
- Webhooks: a signature or bearer token, then ingest, dedup and complete.
- Money is held as integer minor units ([[store-money-as-integer-minor-units]]).
- Inputs: no input or variable named after a column the function writes to ([[avoid-column-named-function-inputs-in-xano]]); explicit input lists instead of `dblink` on edits; test switches are optional inputs ([[make-simulate-test-switch-inputs-optional]]).

### Evidence

- Postman `_tests` (folders 1, NEG, 3, 4): 86 tests covering auth and refresh, cross-user and invalid-input negatives, the full order flow (checkout → Stripe → PDF → HPBC → shipped) and cancel/refund.
- 2026-10-23: 85/86. The one failure was a stale pounds conversion in a test assertion, since fixed.
- Final regression run, 2026-10-23: **86/86 passed** (orders 180 and 181).

### Phase 1 quick settings (Xano pre-launch checklist)

- [x] Refreshed the `app` OpenAPI spec into the repo with `npm run update:openapi` (`app` group only; the `webhooks` export was dropped on 28/10)
- [x] Set Swagger to private for both groups (repo `.env` points at `apispec:1pgd39RE` with the docs token)
- [x] Turned on sensitive-data flags (`users.password`, `magic_link`, `temp_login`; `user sessions.refresh_token`). Note: these only mask `dblink` inputs
- [x] 2FA on the Xano account (authenticator app)
- [x] Removed the expired metadata API tokens (`metadata-api`, `ncScale`); `cursor-read` kept

### Carried forward (not Phase 1)

- **Before launch:**
  - the `enforce_hidden_fields = true` sweep across every `db.add` / `db.edit` (sized from the mirror on 2026-10-24: **199 of 222** write statements still say `= false`; in XanoScript, leaving the line out means enforced)
  - rate limiting ([[add-per-endpoint-rate-limiting-in-xano]])
  - the parental PIN gate ([[parental-gate-on-profile-switch]])
  - the dev/prod split, now Xano branches ([[use-xano-branches-for-dev-and-prod]])
  - endpoint inventory, CORS, test-data cleanup, and a backup before launch
  - iOS Universal Links / Android App Links
- HPBC bearer token that appeared in chat: rotated (confirmed 2026-10-23).
- **Accepted risk:** request history stays on for token-issuing auth endpoints while only test accounts exist (outputs show tokens). Revisit before launch or if anyone else gets workspace access.
- **Phase 2:** Stripe webhook branching by mode; S3/CloudFront private media (Phase 1.5).

