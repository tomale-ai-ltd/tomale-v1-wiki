---
type: living-doc
title: v1-feature-map
project: tomale-rn-v1
status: current
version: 1.5
date: 2026-10-28
last_verified: 2026-12-18
owner: vault
related:
  - "[[roadmap]]"
  - "[[v1-audit]]"
  - "[[1-prd-tomale-react-native-app-v1]]"
---

# V1 feature map

One row per V1 feature: where it is specified, which slice builds it, which backend endpoints it uses, and how far it has got. The ids are the values used in the `features:` frontmatter of decisions and PRDs. Cross-cutting ids (`X-security`, `X-platform`, `X-testing`, `X-process`) are not features and are not listed here.

**Sources:** the `app` and `webhooks` groups in the Xano mirror (`Repos/tomale-xano`, synced 24/10/2026), [[Repos/tomale-rn-test/memory/data-model|data-model]] (generated 28/10), the app repo (`wip/pre-restructure-2026-10-24`) and [[v1-audit]]. Speckit numbers from 007 onwards are assigned when `/speckit.specify` runs; the ones below are the expected order, not yet created.

**Status key:** **Built** = backend done and covered by `_tests` · **Backend only** = endpoints exist, no app screens · **Partial** = some backend missing · **Not started**.

## Features

| Id | Feature | PRD | Slice / spec | Backend (endpoints in `app` unless noted) | Status | Key decisions |
|---|---|---|---|---|---|---|
| F-auth | Sign-up, login, verify email, magic link, refresh, logout | [[1-prd-tomale-react-native-app-v1]] | 000 (002 auth baseline, 006 HTTP client, expected **007** session handling, M1 PR D) | `auth/signup`, `auth/login`, `auth/me`, `auth/refresh`, `auth/verify_email`, `auth/request_magic_link`, `auth/complete_magic_link`, `auth/reset_password` | Built and tested: backend (Postman `_tests`; `auth/login` and `auth/signup` return `session_id` since 05/11); app session handling in speckit 007 (06/11): SecureStore, one Axios 401 interceptor with a shared refresh, sign-out rules, Sentry account and profile id. Sign-up captures the account country (shown and changeable) | [[write-stories-in-the-english-of-the-account-country]], [[use-expo-secure-store-for-client-tokens]], [[use-axios-401-interceptor-for-client-auth-session-handling]], [[return-401-invalid-refresh-token-from-auth-refresh]], [[use-https-web-intermediary-for-magic-link-redirect]] |
| F-onboarding | Walkthrough, account creation | umbrella | not slotted | `users/me/complete_onboarding` | Backend only (app has an `(onboarding)` route stub) | — |
| F-account | Settings, preferences, username, support | umbrella | not slotted | `users/me` PATCH, `users/me/image`, `utilities/upload_image` | Backend only. **No account-deletion endpoint** (App Store requirement) | [[collapse-bool-preference-endpoints-into-users-me]], [[make-username-user-editable]], [[replace-support-requests-endpoint-with-mailto-ops-inbox]] |
| F-profiles | Household profiles, child profiles, avatars, PIN gate on switching | [[PRD-Profiles]] | M3 → **009** | `users/user_profiles` GET/POST, `users/user_profiles/{id}` PATCH/DELETE, `auth/select_profile` | Backend built 12/11 (profiles, PIN gate, assign, delete moves stories; Postman folder 6); app not started | [[adopt-unified-user-profiles-table]], [[carry-active-profile-in-token-extras]], [[cap-profiles-at-one-adult-and-six-children]], [[use-bundled-preset-avatars-for-profiles]], [[parental-gate-on-profile-switch]] |
| F-notifications | In-app alerts inbox, deep links, transactional email | umbrella | not slotted | `user_alerts` GET, `user_alerts/{id}` GET/PATCH, `users/user_alerts/mark_all_read`; Resend functions | Backend only; alerts have an audience (`all`, `parents`, `profile`) since 13/11. Push deferred post-V1 | [[scope-user-alerts-as-in-app-inbox]], [[defer-push-notifications-until-post-v1]], [[use-per-build-variant-url-schemes]] |
| F-characters | Characters screen, create (form), view, delete | [[PRD-Characters]] | 100 → expected **008** | `characters` GET/POST, `characters/{id}` GET/DELETE, `characters/{id}/model` | Partial: household-wide (as built); parent-only delete, favourites, story linking and re-create image to build before 007 | [[share-characters-across-the-household]], [[moderate-names-in-two-stages]] |
| F-character-chatbot | AI-assisted character creation | [[PRD-Chatbot-Create-Character]] | 500 → expected **014** (M6a, in V1) | a new character message endpoint like 011's (`conversations/{id}/message` is deleted before launch) | Not started | [[include-ai-character-creation-in-v1]] |
| F-story-create | Themes, art styles, story setup | umbrella | part of 200 | `themes` GET, `artwork_style` GET (+ `{id}`), `instant_stories` POST | Done in 011 (themes and styles with plan locks) | [[return-full-artwork-catalogue-with-locked-tiles]] |
| F-story-chatbot | Chatbot story creation | [[PRD-Chatbot-Story-Conversations]] | 200 → expected **011** | Story actions on `instant_stories/{id}` (see `api/openapi/xano.yaml`) | **Done in 011** (04/12, PR #41) | — |
| F-story-generation | Story text and images, moderation, status lifecycle | none (architecture: [[story-creation-flow]], [[image-generation-flow]]) | background for 200 | `instant_stories/{id}/model`, `…/page_text`, `…/cover_image`, `…/page_image`; tasks `image_worker_tick`, `pdf_worker_tick` | Built (slow: 10–15 min per story, Phase 2). Stories are written in the English of the account country | [[write-stories-in-the-english-of-the-account-country]], [[formalise-story-status-lifecycle]], [[defer-image-pipeline-throughput-to-phase-2]], [[gate-image-generation-with-entitlements-at-story-creation]] |
| F-parental-oversight | Approval of sensitive stories | [[PRD-Parental-Oversight-Content-Approval]] | M3 → **010** | flags on `instant_stories`; order gate in `store_orders` POST and checkout | Backend built 13/11 (approve/reject, alert audiences, waiting card, email; Postman folder 7); app not started | [[per-child-story-visibility]], [[block-ordering-of-stories-awaiting-parental-approval]] |
| F-bookshelf | Bookshelf, story detail, e-reader, read-to-me | [[PRD-E-Reader]] | 300 → expected **012** | `instant_stories` GET, `instant_stories/{id}` GET/DELETE | Backend built 09–10/12 (012 R0–R13): page narration in the background, reading progress per profile on the server, household favourites; app in speckit 012 | [[split-list-and-detail-projections]], [[drop-library-and-pdf-download-from-v1]], [[store-reading-progress-on-the-server-per-profile]], [[narrate-pages-in-the-background-without-holding-up-stories]], [[add-search-filters-and-household-favourites-to-the-bookshelf]], [[let-only-parents-delete-finished-stories]], [[use-the-single-page-reader-layout-on-every-screen]] |
| F-store | Store, checkout, order history, cancel | [[PRD-Store-Orders]] | 400 → expected **013** | `products`, `shipping_options` (+ `{id}`), `store_orders` GET/POST, `store_orders/{id}` GET/PATCH, `store_orders/{id}/cancel`, `stripe/create_checkout_session`, `stripe/check_order_paid` | Built and tested; e-reader preview and in-app checkout return are app work | [[use-e-reader-preview-before-order-payment]], [[return-from-stripe-checkout-via-in-app-browser-sheet]], [[delay-hpbc-submission-with-30-minute-cancellation-window]] |
| F-print-fulfilment | Print PDFs (Papermill), HPBC/Pureprint submission and callbacks | [[PRD-Order-PoD-System]] | background for 400 | `webhooks`: `hpbc/webhook_statusCallbackUrl`, `…_Error`; task `hpbc_submit_due_orders` | Built and tested (staging SKU) | [[make-hpbc-create-order-a-single-fail-closed-request]], [[enforce-forward-only-hpbc-callback-status-transitions]] |
| F-payments | Stripe payments, transactions, refunds, webhooks | [[PRD-transaction-webhooks-micro-prd]] | background for 400 | `webhooks`: `stripe/webhook_payment_confirmation`; tasks `reconcile_order_refunds`, `reconcile_stripe_customers` | Built for book orders; subscription events not handled | [[store-money-as-integer-minor-units]], [[split-refund-model-into-self-service-and-support-paths]], [[defer-stripe-webhook-mode-branching-to-phase-2]] |
| F-subscriptions | Tiers, entitlements, usage limits, in-app purchase | [[PRD-Subscription-Entitlement-System]] | not slotted (backend track, [[roadmap]]) | `subscriptions` GET (+ `{id}`) only | Not started. Free and Creator only (Club V2); Apple and Google through RevenueCat | [[gate-image-generation-with-entitlements-at-story-creation]], [[use-revenuecat-for-in-app-subscriptions]] |
| F-home | Home dashboard: greeting, recent stories, favourite characters, announcements (offers parent-only), onboarding-task card, badges | [[PRD-Home-Dashboard]] (stub) | not slotted (after Bookshelf) | `activities` and `fact/random` to decide; announcements source to build | Not started | [[use-profile-aware-bottom-tabs-with-home-dashboard]] |
| F-rewards | Celebrations and badges (children); first-month onboarding tasks with rewards (parents) | [[PRD-Rewards-Onboarding-Tasks]] (stub) | not slotted (celebrations with each creation flow; tasks after M6 and M8) | None yet: task definitions, progress, rewards ledger, Stripe coupons, RevenueCat offers | Not started | [[split-rewards-into-celebrations-and-onboarding-tasks]] |
| F-phonics | Optional phonics focus in story creation (scheme, phase, stage → graphemes and tricky words in the generation prompt) | [[PRD-Chatbot-Story-Conversations]] §5c | 200 → expected **011** | `phonics/phonics_schemes` GET, `…/{id}/stages` GET; up-to-stage functions | Done in 011: prompt-only focus (graphemes up to the stage, the stage's own tricky words). Reader sound highlighting in 012 (words tagged after the text); read-along highlighting and a printed phonics page later | [[add-phonics-focus-to-story-creation]], [[highlight-phonics-sounds-in-the-reader-from-a-tagging-call]] |

## Not in V1

The full list of deferred items, with reasons, is [[v2-backlog]].

- **Library** (the public, shared story library) and **downloadable PDFs**: [[drop-library-and-pdf-download-from-v1]].
- **Push notifications**: [[defer-push-notifications-until-post-v1]].
- **Story sharing and reviews**: [[remove-instant-story-reviews-endpoint]].

## Endpoints with no feature

`activities` GET and `fact/random` GET (home-screen content) belong to no PRD. They stay as small extras until a PRD claims them or they're removed; [[PRD-Home-Dashboard]] may claim them.
