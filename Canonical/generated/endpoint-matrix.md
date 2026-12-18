---
type: reference
title: endpoint-matrix
project: tomale-rn-v1
status: current
owner: generated
---

# Endpoint matrix (generated)

Generated from the Xano mirror `tomale-xano` at commit c34ce21 2026-12-18 00:55 by `Project/Automation/generate-endpoint-matrix.py`. Do not edit: it is rewritten on every pipeline run. It is only as fresh as the last mirror pull. Scope is inferred from the code (`auth`, `$auth.id`, `active_profile`, `PARENT_PROFILE_REQUIRED`) and is not a substitute for reading the endpoint. Rules: [[security-model]] §1–2.

**73 `app` endpoints** reachable, 1 disabled, 5 `webhooks`.

| Group | Method | Path | Auth | Scope | Notes |
|---|---|---|---|---|---|
| `app` | GET | `/activities` | users | Reference (any signed-in user) |  |
| `app` | GET | `/artwork_style` | users | Reference (any signed-in user) |  |
| `app` | GET | `/artwork_style/{artwork_style_id}` | users | Reference (any signed-in user) |  |
| `app` | POST | `/auth/complete_magic_link` | none | Public | 3× hidden fields off |
| `app` | POST | `/auth/login` | none | Public | history 100; 1× hidden fields off |
| `app` | POST | `/auth/logout` | users | Owner |  |
| `app` | GET | `/auth/me` | users | Owner + active profile |  |
| `app` | POST | `/auth/refresh` | none | Public | 1× hidden fields off |
| `app` | POST | `/auth/request_magic_link` | none | Public |  |
| `app` | POST | `/auth/resend_verification` | users | Owner |  |
| `app` | POST | `/auth/select_profile` | users | Owner + active profile | 1× hidden fields off |
| `app` | POST | `/auth/signup` | none | Public | 4× hidden fields off |
| `app` | GET | `/auth/verify_email` | none | Public | 1× hidden fields off |
| `app` | GET | `/characters` | users | Owner + active profile |  |
| `app` | POST | `/characters` | users | Owner |  |
| `app` | DELETE | `/characters/{characters_id}` | users | Owner + active profile, parent only | 1× hidden fields off |
| `app` | GET | `/characters/{characters_id}` | users | Owner + active profile |  |
| `app` | PATCH | `/characters/{characters_id}/flags` | users | Owner + active profile, parent only |  |
| `app` | POST | `/characters/{characters_id}/regenerate_image` | users | Owner | 2× hidden fields off |
| `app` | GET | `/conversations` | users | Owner |  |
| `app` | POST | `/conversations` | users | Owner | 1× hidden fields off; dblink input |
| `app` | DELETE | `/conversations/{conversations_id}` | users | Owner | 1× hidden fields off |
| `app` | GET | `/conversations/{conversations_id}` | users | Owner |  |
| `app` | POST | `/conversations/{id}/message` | users | Owner | appends to chat_messages |
| `app` | GET | `/fact/random` | users | Reference (any signed-in user), profile-gated |  |
| `app` | GET | `/instant_stories` | users | Owner + active profile | history 100 |
| `app` | POST | `/instant_stories` | users | Owner + active profile |  |
| `app` | DELETE | `/instant_stories/{id}` | users | Owner + active profile, parent only | 1× hidden fields off |
| `app` | GET | `/instant_stories/{id}` | users | Owner + active profile |  |
| `app` | PATCH | `/instant_stories/{id}` | users | Owner + active profile |  |
| `app` | GET | `/instant_stories/{id}/conversation` | users | Owner + active profile | history 0 |
| `app` | POST | `/instant_stories/{id}/cover_image` | users | Owner | 1× hidden fields off |
| `app` | POST | `/instant_stories/{id}/idea` | users | Owner + active profile | history 0 |
| `app` | POST | `/instant_stories/{id}/ideas` | users | Owner + active profile | history 0 |
| `app` | POST | `/instant_stories/{id}/model` | users | Owner |  |
| `app` | POST | `/instant_stories/{id}/page_image` | users | Owner | 1× hidden fields off |
| `app` | POST | `/instant_stories/{id}/page_text` | users | Owner + active profile |  |
| `app` | POST | `/instant_stories/{id}/reading` | users | Owner + active profile | history 0 |
| `app` | POST | `/instant_stories/{id}/surprise` | users | Owner + active profile | history 0 |
| `app` | POST | `/instant_stories/{instant_stories_id}/approve` | users | Owner + active profile, parent only |  |
| `app` | POST | `/instant_stories/{instant_stories_id}/assign` | users | Owner + active profile, parent only |  |
| `app` | POST | `/instant_stories/{instant_stories_id}/characters` | users | Owner + active profile |  |
| `app` | PATCH | `/instant_stories/{instant_stories_id}/flags` | users | Owner + active profile |  |
| `app` | POST | `/instant_stories/{instant_stories_id}/reject` | users | Owner + active profile, parent only |  |
| `app` | GET | `/phonics/phonics_schemes` | users | Reference (any signed-in user) |  |
| `app` | GET | `/phonics/phonics_schemes/{phonics_schemes_id}/stages` | users | Reference (any signed-in user) |  |
| `app` | GET | `/products` | users | Reference (any signed-in user) |  |
| `app` | GET | `/products/{id}` | users | Reference (any signed-in user) |  |
| `app` | GET | `/shipping_options` | users | Reference (any signed-in user) |  |
| `app` | GET | `/shipping_options/{shipping_options_id}` | users | Reference (any signed-in user) |  |
| `app` | GET | `/store_orders` | users | Owner + active profile, parent only |  |
| `app` | POST | `/store_orders` | users | Owner + active profile, parent only | 1× hidden fields off |
| `app` | GET | `/store_orders/{store_orders_id}` | users | Owner + active profile, parent only |  |
| `app` | PATCH | `/store_orders/{store_orders_id}` | users | Owner + active profile, parent only | 1× hidden fields off |
| `app` | POST | `/store_orders/{store_orders_id}/cancel` | users | Owner + active profile, parent only | 3× hidden fields off |
| `app` | GET | `/story_allowance` | users | Owner | history 0 |
| `app` | GET | `/stripe/check_order_paid` | users | Owner + active profile, parent only |  |
| `app` | GET | `/stripe/create_checkout_session` | users | Owner + active profile, parent only | 1× hidden fields off |
| `app` | GET | `/subscriptions` | users | Owner + active profile, parent only |  |
| `app` | GET | `/subscriptions/{subscriptions_id}` | users | Owner + active profile, parent only |  |
| `app` | GET | `/themes` | users | Reference (any signed-in user) |  |
| `app` | GET | `/user_alerts` | users | Owner + active profile |  |
| `app` | GET | `/user_alerts/{user_alerts_id}` | users | Owner + active profile |  |
| `app` | PATCH | `/user_alerts/{user_alerts_id}` | users | Owner + active profile |  |
| `app` | PATCH | `/users/me` | users | Owner | 2× hidden fields off |
| `app` | POST | `/users/me/complete_onboarding` | users | Owner | 1× hidden fields off |
| `app` | PATCH | `/users/me/image` | users | Owner + active profile | 2× hidden fields off |
| `app` | POST | `/users/me/pin` | users | Owner + active profile, parent only |  |
| `app` | PATCH | `/users/user_alerts/mark-all-read` | users | Owner + active profile |  |
| `app` | GET | `/users/user_profiles` | users | Owner |  |
| `app` | POST | `/users/user_profiles` | users | Owner + active profile, parent only |  |
| `app` | DELETE | `/users/user_profiles/{user_profiles_id}` | users | Owner + active profile, parent only |  |
| `app` | PATCH | `/users/user_profiles/{user_profiles_id}` | users | Owner + active profile, parent only |  |
| `app` | POST | `/utilities/upload_image` | users | Disabled |  |
| `webhooks` | POST | `/hpbc/webhook_statusCallbackUrl` | none | Webhook (verified in stack) | history 100 |
| `webhooks` | POST | `/hpbc/webhook_statusCallbackUrl_Error` | none | Webhook (verified in stack) | history 100 |
| `webhooks` | POST | `/image_jobs/result` | none | Webhook (verified in stack) | history 0; 13× hidden fields off |
| `webhooks` | POST | `/stripe/webhook_payment_confirmation` | none | Webhook (verified in stack) | history 1000; 6× hidden fields off |
| `webhooks` | POST | `/test/callback_verify` | none | Webhook (verified in stack) | history 0 |
