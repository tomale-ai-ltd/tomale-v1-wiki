---
type: living-doc
title: backend-xano
project: tomale-rn-v1
status: current
version: 1.4
date: 2026-11-05
last_verified: 2026-12-18
owner: vault
related:
  - "[[security-model]]"
  - "[[test-suite]]"
  - "[[stack]]"
  - "[[agent-context-sync]]"
---

# Backend: Xano

How the Xano backend is organised, the conventions every change follows, and the XanoScript gotchas that have cost time. Access rules are in [[security-model]]. Endpoint-level detail is in the code: the read-only mirror at `Repos/tomale-xano`, which is the source of truth (published code beats this page).

## 1. Workspace

| Item | Value |
|---|---|
| Workspace | `tomale.ai`, Launch plan |
| Branches | `v1` (live, the only branch). Dev/prod as two branches is decided but not set up ([[use-xano-branches-for-dev-and-prod]]) |
| API groups | `app` (everything the app calls, base `https://api.tomale.ai/api:1pgd39RE`) and `webhooks` (Stripe and HPBC) ([[consolidate-xano-api-groups-into-app-and-webhooks]]) |
| Size (mirror, 04/12) | 71 `app` endpoints (+1 disabled), 3 webhooks, 81 functions, 10 background tasks, 40 tables with 3 table triggers |
| Mirror | Xano GitHub sync → `tomale-ai-ltd/tomale-xano` (read-only), cloned at `~/Developer/tomale/tomale-xano` and exposed as `Repos/tomale-xano` ([[mirror-xano-workspace-to-github-read-only]]) |
| Generated specs | `npm run update:openapi` (app contract) and `npm run update:datamodel` (schema) in the app repo ([[generate-data-model-and-api-contract-from-xano]]) |
| Who changes it | Only Kyle publishes. Xano AI or Claude draft; drafts are reviewed against the mirror file after a `git pull` ([[keep-agents-out-of-xano-no-mcp]], [[operating-model]] §3.2) |

## 2. Function folders

| Folder | What lives there |
|---|---|
| `ai_pipeline/` | Story model, page text, moderation (story and name), image orchestration, claim/worker/executors for cover, page and character images, completion check. |
| `docgen/` | PDF jobs: orchestrator, claim, worker, cover and inner executors, Papermill calls, `reconcile_order_fulfilment` |
| `ecommerce/` | Stripe customer, shared webhook ingest and complete functions |
| `payments/` | `stripe_refund_order` |
| `print on demand/` | `hpbc_create_order`, `hpbc_update_order` |
| `notifications/` | `create_user_alert`, broadcast, mark-read |
| `phonics/` | Grapheme and exception lookups by stage |
| `admin/`, `housekeeping/` | Profanity check, JWT and magic-link helpers, Resend send functions, one-off migrations (run manually) |
| `api/` | Character edit and image/attachment uploads used by endpoints |
| `story/` | `log_event` (the only writer of `chat_messages`), `monthly_allowance` (the cap shared by page_text and `GET /story_allowance`) |
| `moderation/`, `safeguarding/` | `check_idea` (stages idea and surprise; surprise never strikes), `apply_strike_rule` (3 strikes in 30 days and no flag in that window → `flag_account` row and a review email), `safeguarding/alert_recipient` (env `safeguarding_alert_email`) |
| `stories/`, `test/` | `visible_story_ids`; `reset_fixtures` (no endpoint, run by hand; [[test-suite]]) |

**Legacy still in the workspace** (candidates for the pre-launch clean-up): `print on demand/mixam_*` (2), `webhooks/make_com_*` (7), `admin/mixpanel_import_event`.

**Background tasks:** `image_worker_tick`, `pdf_worker_tick`, `hpbc_submit_due_orders` (every 60 s, up to 20 orders), `reconcile_order_refunds`, `reconcile_stripe_customers`, `check_session_expiry`, story/theme/art-style counters, `update_instant_stories_data_model`, `mapping_phonics_stage_exceptions`.

## 3. Rules for agents (mirrored to Xano AGENTS.md)

The block below is copied **verbatim** into Xano → Knowledge → AGENTS.md (locked with Enforcement). Edit it here only; the daily pipeline flags a re-paste when it changes ([[agent-context-sync]]). Keep it short: Xano loads it with every prompt.

<!-- xano-agents:start -->
# Tomale backend rules

Backend for Tomale, a children's personalised storybook app (iOS and Android). API groups: `app` (everything the app calls) and `webhooks` (Stripe, HPBC/Pureprint). You draft; Kyle reviews and publishes.

## Identity and access
- Identity comes from `$auth.id`, the active profile from `$auth.extras.active_profile`. Never take user or profile ids from inputs.
- Fail closed: no `active_profile` in the token means refuse (re-login). A missing segment in `$auth.extras.a.b` is a fatal error, so the path must exist.
- User-owned rows carry `users_id`, and every read and write filters on it.
- Parent-only actions (store, orders, subscriptions, approvals, profile create/delete, character archive/delete) require `active_profile.is_child === false` (strict: a null `is_child` is a child), else error code `PARENT_PROFILE_REQUIRED`.
- The token's `active_profile` is always `{id, name, is_child, is_primary}`. Switching into a parent profile needs the parental PIN (`auth/select_profile`).
- A child sees only their own stories (`user_profiles_id`); characters are shared by the household.

## Errors and data
- Domain errors are `inputerror` (HTTP 400) with a machine-readable `code` in the payload, e.g. `ORDER_NOT_PAYABLE`. Never 422.
- Other error types: `notfound` for a missing record and for another user's record (never reveal it exists); `unauthorized` when not logged in; `accessdenied` for a feature that is switched off.
- The `error` field is a short human-readable message, never a status number (the status comes from `error_type`).
- Money is integer minor units (pence) everywhere. Only HPBC is sent pounds.
- Inputs are explicit allowlists; no `dblink`. Never name an input or variable after a column the function writes. Test switches are `bool x?` (optional).
- `db.add` / `db.edit` map columns explicitly. Never write `enforce_hidden_fields = false`.
- Soft delete with `deleted_at` for user content and profiles. Soft-deleted rows are purged 30 days after `deleted_at`, and closed accounts 30 days after `closed_at`, by the scheduled task `purge_closed_accounts` (to build, M7; [[retain-account-data-30-days-after-closing]]). The same task deletes accounts still unconfirmed (`email_verified` false) 7 days after `created_at`, with their profiles and sessions.
- Story conversations are an append-only log written only by `story/log_event`; the app never writes `chat_messages`. `moderation_flags` has no API endpoint.
- Counters such as `images_remaining` are recounted, never decremented.
- Check for empty, not only null: blank values are stored as `""`.
- Before reading `$list.field` from a query result, check `($list|count) > 0` (an empty list makes it a fatal error).
- An optional input whose `false` or empty value is meaningful (a flag that can be turned off, a partial update) is nullable (`bool? x?`, `enum? x? {…}`) and checked with `!== null`.
- Env vars used as numbers are cast to integer.
- Too many requests is `toomanyrequests` (HTTP 429) with code `RATE_LIMITED`. An AI provider that fails after retries returns 503 `{message: "Service unavailable."}` with no code.
- No arithmetic on `now` (`now - 3600000` fails): use `|add_secs_to_timestamp:` or `|transform_timestamp:`.
- Reading a missing key throws: guard object fields with `|has:` (as with the empty-list count rule).
- `==?` and `!=?` drop the clause when the value is null: use them only for optional inputs, never fixed values. Null-safe form: `(field == null || field != value)`.
- A paged `db.query` with `metadata: false` returns a plain list (no `.items`).
- Every AI text call uses JSON-schema structured outputs with `strict: true`.

## Jobs and integrations
- Error and terminal-state handling sits outside success conditionals, so failed jobs never stay stuck.
- `executor_runs` stores small status fields only (url, method, status). Look runs up by `id`, never by timestamp.
- Request history is off (`history = 0`) on any function that sends an API key.
- OpenAI image responses are `b64_json`: decode once before Create File Resource (it re-encodes).

## Guardrails
- Never delete or rename tables, fields, endpoints or data without asking.
- Suggest a manual snapshot before structural changes.
- If the editor shows new code but old behaviour runs, make a tiny edit and republish.
- Prefer fail-closed preconditions. Never reveal whether an account exists.
- Test failure paths, not only the happy path.
- For tables, endpoints and functions, read the live workspace rather than relying on a summary.
- After a schema change, remind Kyle to run `pnpm run update:datamodel` (a new table must also be added to the generator's domain map). After an `app` endpoint change, `pnpm run update:openapi` and the Postman `_tests`.
<!-- xano-agents:end -->

**Sources:** [[security-model]] §1, [[fail-closed-active-profile-resolution]], [[ratify-users-id-as-ownership-field-standard]], [[share-characters-across-the-household]], [[per-child-story-visibility]], [[store-money-as-integer-minor-units]], [[replace-dblink-inputs-with-explicit-allowlists]], [[avoid-column-named-function-inputs-in-xano]], [[make-simulate-test-switch-inputs-optional]], [[defer-workspace-hidden-fields-setting-to-pre-launch-sweep]], [[log-only-small-status-fields-in-executor-runs]], [[find-executor-runs-by-id-not-timestamp]], [[disable-request-history-on-credential-functions]], [[keep-agents-out-of-xano-no-mcp]].

**Known exceptions (pre-launch clean-up):** 14 preconditions still put `422` in the message, and about 20 more put a status number (`404`, `401`, `500`, `413`, `415`) in `error` (mirror, 30/10); 199 statements still say `enforce_hidden_fields = false` ([[pre-launch-checklist]]). Also (04/12, all on the checklist): a page_text setup failure is HTTP 200 `{status: "failed", error_type: "precondition_failed"}` from `debug.stop`; `POST /conversations` still takes a `dblink` input; `POST /conversations/{id}/message` still appends a `user` message to `chat_messages` (the app never calls it; delete at the clean-up); the page-image and cover-image prompt compilers send `json_schema` without `strict: true` (fixed with the `gpt-6-luna` switch, [[move-all-text-model-records-to-gpt-6-luna-together]]).

**Other conventions:**
- **Order numbers:** `{id}-{yyyymmdd}-{users_id}-{instant_stories_id}`, built in a Lambda step (the expression `format_timestamp:"Ymd"` failed).
- **Email verification:** single-use UUID token, 1-hour expiry, landing page on Squarespace (`/verify-email`), back into the app by deep link ([[separate-verify-email-deeplink-from-magic-link-path]]).
- `characters` keeps `status` (archive) and `is_deleted` alongside `deleted_at`, by choice.
- **Parental PIN (12/11):** `users.parental_pin` (password type, internal, never output), `pin_failed_attempts`, `pin_locked`, `pin_set_at`. Set/change with `POST /users/me/pin`; checked by `auth/select_profile` for any parent target; 5 wrong attempts lock it; unlock by email link (`auth/request_magic_link` with `purpose: "reset_pin"`, which clears the PIN on completion). `auth/me` returns `pin_set` and `pin_locked`. `auth/reset_password` was deleted ([[m3-profiles-pin-backend-prep-brief]]).
- **Magic links:** `users.magic_link` carries `issued_at` and `purpose`; a new link is refused only within 60 s of the last (`RATE_LIMITED`); unknown emails get the same reply.
- **Story visibility** has one definition, the function `stories/visible_story_ids`, used for character story counts; `GET /instant_stories` keeps an identical rule, except that a child also gets redacted cards for their own stories awaiting approval.
- **Story creation (011):** the idea only changes through `POST /instant_stories/{id}/idea`, which moderates every version; the conversation log is written only by `story/log_event`; `POST …/page_text` needs `{"instant_stories_id": id}` in the body as well as the path (legacy quirk). Endpoints and shapes: `api/openapi/xano.yaml` and `specs/011-story-creation/` in the app repo.
- **Monthly cap:** `story/monthly_allowance` counts the account's stories with `generation_started_at` in the current Europe/London calendar month and status Preparing, In Queue or Done, against `$env.story_monthly_limit` (default 4; live 4); page_text refuses with `ENTITLEMENT_LIMIT_REACHED` and `resets_at`. `test_mode` accounts are exempt. M8 replaces it with plan limits.
- **AI rate limit:** 20 calls an hour per account across `story_ideas`, `story_surprise` and `story_suggest`, counted from `token_usage`.
- **page_text order:** email check, cap, then `generate_story_page_text`: setup check → `generation_started_at` and the `make` event → moderation of the idea and characters → phonics line appended → text. Rollback clears `generation_started_at`.
- **Moderation:** `moderation/check_idea` keeps the model's enforcement in the row but overrides it to `safeguarding_concern` when `categories_triggered` includes `self_harm`, `abuse_or_exploitation` or `child_safety_csam`. The override is idea and surprise only by choice (Kyle 04/12): page_text moderation follows the model's enforcement, since the idea already passed the override and only changes through `/idea`. A safeguarding story keeps no `blocked_reason` (only `moderation_flags.reason`) and is shown only to the creating profile as `{id, status, blocked_kind}`.
- **Story visibility:** `stories/visible_story_ids` counts Done stories only, never deleted or safeguarding ones, so character story counts ignore drafts and refused ideas. Orders, reading progress (`POST /instant_stories/{id}/reading`) and favourites (`PATCH /instant_stories/{id}/flags`) require Done (`STORY_NOT_READY`, HTTP 400).
- **Plan level:** `GET /auth/me` returns `user.plan_level` (integer, 0 if unset) and `user.subscription_active`; the app locks a theme or style when `item.plan_level > user.plan_level`.
- **User files (storage):** every user file (pictures, page narration, print PDFs, parent uploads) lives in the private S3 bucket. Xano stores the S3 key, never a public URL, and reads return expiring CloudFront signed links (one hour; for print PDFs, a link valid for several days created at HPBC submission). Until the cut-over and M9, reads accept both a key and the old native URL. The gateway writes what it makes (pictures, and narration from the cut-over, returning the key instead of raw MP3); PDFs and parent uploads are written by Xano through one-off presigned upload links from the Lambda signer, so Xano holds no AWS keys ([[store-all-user-files-privately-with-signed-links]]).
- **Approvals (M3 part B, 13/11):** `instant stories` has `approved_by_profile_id`, `approved_at`, `approval_rejected_at`; story reads derive `approval_state` (`none` / `awaiting` / `approved` / `rejected`). `user alerts` has `audience` (`all` default, `parents`, `profile`), `user_profiles_id`, `instant_stories_id`. `notifications/create_user_alert` takes explicit inputs (no `dblink`); `audience: "profile"` requires `user_profiles_id`, so callers fall back to `all` when a story has no profile. Env vars `app_url_scheme`, `approvals_url`, `resend_approvals_template`. Emails sent from pipelines (the approval email in `content_moderation_story_text`) sit inside a `try_catch` so they never fail the pipeline ([[m3-approvals-backend-prep-brief]]).

## 4. Pipelines

Flows with diagrams: [[story-creation-flow]], [[image-generation-flow]], [[order-fulfilment-flow]], [[order-cancellation-and-refund-flow]].

- **Story:** Draft (idea moderated at `/idea`, monthly cap at page_text) → Preparing → In Queue → Done; Blocked from moderation, with `blocked_kind` `content` or `safeguarding` ([[formalise-story-status-lifecycle]]). Text via `generate_story_page_text` with moderation; images queued as `image_jobs` and drained by `image_worker_tick` → `claim_image_jobs` → executors. 10–15 minutes per story; throughput work is Phase 2 off Xano ([[defer-image-pipeline-throughput-to-phase-2]]).
- **Orders:** Stripe `checkout.session.completed` → `webhook_payment_confirmation` (verify, ingest, dedup, transaction row, PDF orchestrator, `submit_after` = paid + 30 min, 1 min for test users) → PDFs by Papermill via `pdf_jobs` → `hpbc_submit_due_orders` → `hpbc_create_order` (one fail-closed request; marks the order Error and releases `hpbc_lock` on every failure path) → HPBC callbacks move status forward only ([[delay-hpbc-submission-with-30-minute-cancellation-window]], [[make-hpbc-create-order-a-single-fail-closed-request]], [[mark-order-error-on-hpbc-rejection-and-clear-lock]], [[enforce-forward-only-hpbc-callback-status-transitions]]).
- **Staging vs live print:** `users.test_mode` picks the SKU (`products.hpbc_sku_test` / `hpbc_sku_live`; the decision's "staging" name was never used in the schema) and fails closed to test ([[key-hpbc-environment-switch-off-stripe-test-mode]]).
- **Cancel and refund:** self-service within the window → automatic full Stripe refund with idempotency key `refund_{order}_{attempt}`; misprints go through support ([[automate-full-refund-on-self-service-cancel]], [[split-refund-model-into-self-service-and-support-paths]]).

## 5. Integrations

| Service | Used for | Where | Notes |
|---|---|---|---|
| OpenAI | Text: story text and the page and cover prompt compilers (Chat Completions); moderation (text, name), suggest, ideas and surprise (Responses API). Models set in `data_models` (`gpt-4o-mini`; moderation-text `gpt-5.4-mini`), except `generate_story_model` and `generate_character_model`, which hard-code `gpt-4o-mini`. All move to `gpt-6-luna` before 14/01/2027 ([[move-all-text-model-records-to-gpt-6-luna-together]]). Images `gpt-image-2.6-flare` since 24/11 | `ai_pipeline/`, story endpoints | Image responses are always `b64_json` |
| Image gateway (Cloud Run, GCP `tomale-image-dev` / `tomale-image-prod`) | Read-aloud audio (`POST /v1/tts`, Google Chirp 3 HD `en-GB-Chirp3-HD-Autonoe`, `eu`); image batches later | Planned `page-audio` executor | HMAC-SHA256 over `timestamp.body` (`X-Tomale-Timestamp`, `X-Tomale-Signature`, 5-minute window); secret into a Xano env var when page-audio is built (dev → dev, prod → prod). Raw MP3 back with `X-Tomale-Characters` and `X-Tomale-Cost-Usd` on 200 for `token_usage`; text up to 4,500 bytes; 429 with `Retry-After`. Contract: `Repos/tomale-image-gateway/contracts/gateway.openapi.yaml` |
| Stripe | Book checkout, refunds, customers | `ecommerce/`, `payments/`, webhook | Test/live chosen per user by `test_mode`; subscriptions not built |
| HP Brand Centre / Pureprint | Print fulfilment | `print on demand/`, 2 callbacks | Bearer-token callbacks; 6 customer-facing statuses ([[scope-hpbc-callbacks-to-six-customer-facing-statuses]]) |
| Papermill | Cover and inner print PDFs | `docgen/` | Request history 0 |
| Resend | Transactional email | `admin/resend_*` | Internal functions only ([[replace-sendgrid-with-resend-for-transactional-email]]) |
| Squarespace (www.tomale.ai) | Email verification, magic-link and checkout landing pages | — | Checkout return moves into the app ([[return-from-stripe-checkout-via-in-app-browser-sheet]]) |

## 6. XanoScript gotchas

Rules that follow from gotchas are in the §3 block. These are the remaining traps:
- An `object { schema }` with an empty schema block serialises as `[]`, not `{}`, when values are set with `|set`.
- `regex_match` is deprecated: use `regex_matches`. `lambda_map` needs a quoted string and a timeout.
- Xano JWE tokens can't be decoded client-side; track expiry by time.
- Metadata API filters are query-string parameters on GET; in a JSON body they're silently ignored.
- A column-named input once silently overwrote `created_at` and `message` (hence the naming rule).
- An object built from `$auth.extras` in a response is exported to OpenAPI as a string (`auth/me`, 06/11); since 12/11 its shape lives in the app's OpenAPI overlay.
- `$list.field` on an empty list is a fatal "Unable to locate var" (found 11/11 in `stories/visible_story_ids`; it broke the child Characters screen until guarded). Hence the count rule.
- A loose `== false` is true for null: the 05/11 favourites bug and the parent checks fixed on 11/11. Hence strict parent checks.
- Xano AI can leave a table name blank (`db.query ""`), which fails at runtime with "Invalid syntax: missing parameter - dbo" (12/11, profile delete and story assign). Check table names in every draft; the stories table is `"instant stories"`.
- On `admin/resend_dynamic_send` calls, check `variables`: on 13/11 a blanked `variables` sent the approval email with no link, and nothing failed (the send is inside a `try_catch`).
- `$output` is reserved (it is the addon reference to the record being fetched); don't name a stack variable `$output` (12/11, `GET /instant_stories/{id}`).
- XanoScript has no syntax to declare a response schema: any response built in the stack exports to OpenAPI as an empty object. The app keeps those shapes in `api/openapi/overrides.yaml` with recorded fixtures ([[RS-2026-11-12-01]]).
- Omitted optional inputs aren't null unless declared nullable: `bool x?` arrives as `false`, `enum x?` as `""`, and a loose `!= null` treats `false` as null. On 05/11 this first stopped anyone unfavouriting a character, then (after a switch to `!==`) blanked `status` on every flags PATCH; fixed with `bool? is_favourite?` and `enum? status?` (hence the nullable-inputs rule).
- Run & Debug tokens carry no `auth.extras`, so anything reading `active_profile` fails there: test through Postman.
- A misspelt enum value can't be fixed in place without a migration: `moderation_flags.categories_triggered` became a text list (03/12).
- Character pictures use the `data_models` record pinned on each character (`characters.data_models_id`); page and cover use the default record for their type at run time. Changing models means editing every character-image record in use (24/11).
