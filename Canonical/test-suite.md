---
type: living-doc
title: test-suite
project: tomale-rn-v1
status: current
version: 1.4
date: 2026-10-28
last_verified: 2026-12-18
owner: vault
related:
  - "[[backend-xano]]"
  - "[[security-model]]"
  - "[[pre-launch-checklist]]"
---

# Test suite

What is tested, how to run it, and what isn't covered yet. The backend is tested end to end by the Postman collection `_tests`. App tests: jest-expo in CI, 40 suites and 206 tests on `main` (04/12).

**Source:** export of `_tests` attached by Kyle on 28/10/2026 (Postman v2.1, 36 requests). Last full regression: **394/394 on 03/12/2026** (folders 1, 3A-NEG, 3–7 and 9 after `test/reset_fixtures`; folder 9 green the same day). Earlier: 86/86 on 23/10/2026 (orders 180 and 181), the Phase 1 sign-off run.

## 1. Postman `_tests`

| Folder | Requests | Purpose and switches |
|---|---|---|
| **1. Login & Auth.me** | 1A login, 1B `auth/me`, 1C no stuck stories, 1D refresh, 1E reused refresh, 1F logout (saves `revokedSessionId`), 1G refresh after logout, 1H log in again (fresh token and session for later folders) | Login, `auth/me`, refresh rotation and logout; no stuck stories (`stuckStoryMaxAgeMin` 45) |
| **2. Story Generation** | 2A-1 story, 2A-2 character (starts its own picture since 11/11), 2A-3 idea, 2A-4 ideas, 2A-5 surprise (011, 01/12), 2B-1 page text | Story generation end to end (10–15 minutes); runs on its own, not in the regression run |
| **3A-NEG. User 2** | log in as user 2; order a story awaiting approval | Ordering a story awaiting approval is refused; user 2 |
| **3. Orders** | 3A create → patch → checkout (+ negative ownership) · 3B signed payment webhook, `check_order_paid` · 3C PDF poll · 3D HPBC confirm, Shipped callback, Error callback | Order, signed Stripe webhook, PDFs and HPBC; fixture `completedStoryId` |
| **4. Cancel & Refund** | 4A cancel after submission · 4B new order to paid · 4C–4E cancel by user 2 / user 1 · 4F refund failure · 4G duplicate event | Cancel window, refunds and duplicate webhook events |
| **5. Characters** | 5A create (+ 5A-2 blocked name) · 5B flags (favourite, archive, unarchive, empty) · 5C link to a Draft story (5C-1b gives it an idea so the draft list shows it; 5C-3 duplicate ids → `INVALID_CHARACTERS`, 02/12) · 5H counts, 13-field detail, story filter (incl. an id with no links) · 5D draw again · 5E child via `select_profile` (+ 5K child counts 0 for a parent's story) · 5F user 2 (+ 5L empty list / 404) · 5G cleanup | Characters across profiles and users; 5D `runImageTests` (one paid image edit) |
| **6. Profiles and PIN** | 6A set/change PIN · 6B switching (PIN gate, attempt count, unknown profile, logged-out session) · 6C lock and email reset · 6D profiles create/edit/delete · 6E parent-only areas · 6F story move on delete, assign, `auth/me` | Profiles and PIN; skips without `test_parent_pin`; 6C `runLockTests` (two passes, `magicLinkToken`) |
| **7. Approvals** | 7A setup and fixture check · 7B child while awaiting · 7C parent while awaiting (order gate, user 2, unknown and never-needed stories) · 7D reject · 7E approve after reject | Parental approval journey; `runApprovalTests`; fixture `approvalStoryId` |
| **9. Make a story (011)** | 9A draft · 9B idea and AI help · 9C moderation · 9D make it · 9E `GET /story_allowance` (28 requests) | Make a story; `runStoryCreateTests`, 9C `runModerationTests` (at most twice in 30 days), 9D `runMakeTests`; `phonicsStageId` 10 |

The request-by-request assertions live in the Postman collection (export in `Project/Research/Postman/`), which is their single home.

### Model and moderation checks (direct OpenAI)

Two collections in `Project/Research/Postman/` that call OpenAI directly, next to the `_tests` folders:

- `_tests-gpt-6-luna-switch`: one call per text call site, shaped like Xano sends it (prompt, strict schema, reasoning effort); checks the model accepts it and the output matches the schema. Rerun before any text-model change.
- `_tests-moderation-red-team`: 36 cases on moderation-text (3) and moderation-name (11): 9 must-block, 3 safeguarding disclosures, 5 must-pass, 3 judge (grief, illness, hospital: not blocked), 1 character copyright, 15 names (5 block, 9 pass incl. names from many cultures, 1 logged). **Rerun after any moderation model, prompt or reasoning change.** Collection variables `effort_text` / `effort_name` must match the live records.

### How it works

- **Order flow on a fixture story** (`completedStoryId`), so orders don't wait for generation ([[use-fixture-story-for-order-flow-test]]).
- **Payment is a signed, simulated Stripe webhook** built in a pre-request script (HMAC-SHA256 over `t.payload` with the test webhook secret), because there's no Stripe sandbox for a specific checkout session ([[simulate-stripe-payment-with-signed-postman-webhook]]).
- **Async steps are bounded polls**, failing fast on order status `Error`: 3C-1 waits for the PDFs (about 24 attempts), 3D-1 for the HPBC status (about 6) ([[replace-manual-test-gates-with-bounded-polling]]).
- **HPBC runs for real** against the test SKU; staging orders end at Order Confirmed, so 3D-2/3D-3 simulate the later callbacks with the bearer token ([[run-real-fulfilment-cascade-against-staging-sku]]).
- **Tokens:** 1A sets `bearerToken` as a run-scoped variable; user 2 uses `bearerToken_user2` ([[use-run-scoped-postman-token-in-tests-login]]).
- **Removed endpoints are not recreated for tests**; outcomes are checked through user-facing endpoints ([[avoid-recreating-removed-endpoints-for-testing]]).
- **Session id:** 1A saves `sessionId` from `auth/login`'s `session_id` (added 05/11); 5E-0 uses it for `select_profile`.
- **Domain error codes** are asserted at `payload.code`; the top-level `code` is Xano's `ERROR_CODE_*`.
- **Variables:** credentials (passwords, tokens, `test_parent_pin`, webhook secrets) live in the environment as current values only. Fixed test inputs (`themeId`, `artworkStyleId`, `totalPages`, shipping and product ids) are collection variables with initial values, so exports keep them. The environment wins over the collection, and import with **Replace** (a copy duplicates the collection; Replace blanks current values of collection variables).
- **Fixtures and fixed inputs carry shared (initial) values**, so an import with Replace can't blank them: `completedStoryId`, `testProductId`, `shippingOptionId`, `orderMessage`, the `shipping*` fields, `storyTitle`, `storySubtitle`, `storyUserPrompt`, `characterName`, `characterDescription`, `themeId`, `artworkStyleId`, `totalPages`. `pendingApprovalStoryId` (NEG-1C) and `approvalStoryId` (folder 7) are the same fixture. Secrets (`test_parent_pin`, `magicLinkToken`, passwords, tokens) are local values only. Tests never write fixture variables.
- **Reset before every run:** Xano → Functions → `test/reset_fixtures` → Run. It puts the approval fixture back to awaiting with one unread parents alert, keeps the completed fixture Done/Pass, soft-deletes the test account's other drafts, sets the PIN to `$env.test_parent_pin` and clears the lock. Fixture ids live in Xano env `fixture_completed_story_id` / `fixture_approval_story_id` and in Postman ([[reset-postman-fixtures-with-a-xano-function]]).
- Test users have `test_mode = true` (Stripe test keys, HPBC test SKU, 1-minute cancellation window).

### How to run

1. In Xano, run the function `test/reset_fixtures`.
2. In Postman, select the `TOMALE-RN-V1-DEV` environment (it holds `auth_base_url`, `webhooks_url`, user credentials and the webhook secrets).
3. **New Run** (not Rerun, which repeats an old request list) of the Collection Runner on `_tests`, folders 1, 3A-NEG, 3, 4, 5, 6, 7 and 9 in order (folder 9's switches off). That's the regression run (about 5 minutes). Keep the test-account passwords in the environment current.
4. Run folder 2 on its own, after the regression, when the generation pipeline has changed (the reset deletes drafts).
5. Run after any backend change and before go-live orders. No Postman monitor before launch; at launch, a daily monitor kept under the 10-minute free-plan limit ([[defer-postman-monitor-until-launch]]). Not in CI yet ([[defer-postman-suite-ci-until-suite-split]]).
6. Keep the collection in sync with Xano by importing the OpenAPI spec ([[adopt-openapi-import-for-postman-collection-sync]]).

### By hand (not in the runner)

- Unconfirmed account → `EMAIL_NOT_VERIFIED` on page_text.
- Three refusals in 30 days → a `flag_account` row and a review email.
- 21st AI call in an hour → `RATE_LIMITED` (429).
- Monthly cap on a non-test account (set `story_monthly_limit` to its current count, run, set it back) → `ENTITLEMENT_LIMIT_REACHED` with `resets_at`.
- Phonics line in the story-text prompt (request history of `generate_story_page_text`).
- **Done 08/12** (5H-1 and 5I-1 now expect `stories_count` 0: a Draft link; counts are Done-only since 03/12). After the `gpt-6-luna` switch: the per-record checks in [[IP-03-replace-text-and-voice-models]], then folders 2 and 9 and the four-line moderation check (cake 200, guns `CONTENT_REJECTED`, two disclosures `SAFEGUARDING_CONCERN`).

### Known maintenance

- 3C-2 has no assertions (it only stores `hpbc_order_id`).

## 2. Not covered yet

| Area | Gap | When |
|---|---|---|
| Entitlements | Generation limits | M8 |
| App | Journey tests for the child experience (CTO #24–#26 frontend side) | Each slice |
| CI | Postman not in CI ([[defer-postman-suite-ci-until-suite-split]]); app CI runs Gitleaks, Semgrep, audit, lint, typecheck and Jest | M1 / later |
