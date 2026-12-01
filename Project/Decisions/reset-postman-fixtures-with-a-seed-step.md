---
type: decision
title: reset-postman-fixtures-with-a-seed-step
project: tomale-rn-v1
status: proposed
date: 2026-12-01
related:
  - "[[use-fixture-story-for-order-flow-test]]"
  - "[[use-run-scoped-postman-token-in-tests-login]]"
affects:
  - "[[test-suite]]"
  - Postman `_tests`
  - Xano (new `test` API group)
features:
  - X-testing
---

# Decision: reset-postman-fixtures-with-a-seed-step

## What we decided

Two changes to the Postman `_tests` collection, done together:

1. **Fixtures are never written by tests.** Fixture ids (`completedStoryId`, `approvalStoryId`, the fixture character, shipping, product, theme, style) live in the environment or as collection variables with initial values, or are written only by the seed step. Anything a test creates is stored under its own run-scoped name (`runStoryId`, `runOrderId`, …, via `pm.variables`), never in a fixture variable.
2. **A seed step resets the test accounts before every run.** A new folder 0 "Seed" calls `POST /test/seed` in a new Xano `test` API group (kept out of the `app` group, so it never reaches the app's OpenAPI or client). It puts the fixtures back into a known state and returns their ids, which folder 0 saves.

### `POST /test/seed`
- **Guards:** refuses unless `$env.test_seed_enabled` is `"true"` and the input `seed_secret` equals `$env.test_seed_secret`; only touches users listed in `$env.test_seed_users_ids` that have `test_mode = true`. No auth token needed. `history = 0`.
- **Resets (idempotent, no AI calls, no cost):**
  - completed fixture (`$env.fixture_completed_story_id`): Done, `status_moderation` Pass, approval fields cleared, `is_deleted` false, `blocked_kind` null;
  - approval fixture (`$env.fixture_approval_story_id`): Done, on the test child, `Parental Approval`, `parental_approval_required` true, `parent_approved` false, `approved_at` / `approved_by_profile_id` / `approval_rejected_at` empty, `is_deleted` false, and one unread parents alert for it (replaces the manual reset before folder 7);
  - fixture character (`$env.fixture_character_id`): active, not archived, not deleted;
  - the test users: `test_mode` true, `email_verified` true;
  - Draft stories on the test accounts from earlier runs: soft-deleted, so draft lists start empty.
- **Returns** `{completedStoryId, approvalStoryId, characterId, shippingOptionId, productId, themeId, artworkStyleId}`.

## Why

On 01/12 three runner failures in a row came from fixture variables that a manual run of folder 2 overwrote (`approvalStoryId` became a fresh draft, so NEG-1C placed an order that should have been refused) or that an import blanked (`completedStoryId`, the shipping and message variables). Folder 7 already needs a manual reset in Xano before every run. Keeping track of which records tests may touch is error-prone; a seed step makes every run start from the same state.

## Alternatives considered

- **Fixed fixtures only (part 1 alone):** cheap, but still needs manual resets (folder 7) and drifts when a test edits a fixture.
- **Copy fresh fixture stories each run** from templates: cleaner isolation, but needs a schema flag and page/cover copying. Not needed while resetting works.
- **A separate Xano test data source** (selected by header): full isolation and resettable, but plan-dependent and more setup. Revisit before launch.

## Trade-offs accepted

An endpoint that edits data without a user token exists in the workspace. It's off unless `test_seed_enabled` is `"true"`, needs a secret, and only touches listed test accounts. Before launch: set `test_seed_enabled` to `"false"` in production (add to [[pre-launch-checklist]]).

## Related notes

- [[test-suite]]
- [[use-fixture-story-for-order-flow-test]]
