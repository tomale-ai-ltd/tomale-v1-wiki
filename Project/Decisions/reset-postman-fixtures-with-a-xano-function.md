---
type: decision
title: reset-postman-fixtures-with-a-xano-function
project: tomale-rn-v1
status: accepted
date: 2026-12-01
related:
  - "[[use-fixture-story-for-order-flow-test]]"
  - "[[avoid-recreating-removed-endpoints-for-testing]]"
affects:
  - "[[test-suite]]"
  - Postman `_tests` (collection variables)
  - Xano (new function `test/reset_fixtures`, no endpoint)
features:
  - X-testing
---

# Decision: reset-postman-fixtures-with-a-xano-function

## What we decided

1. **Fixed inputs and fixture ids get initial values.** Every collection variable a test reads but no test writes gets an initial value, so an import with Replace can't blank it: `completedStoryId`, `testProductId` (3), `shippingOptionId` (1), `orderMessage`, the `shipping*` fields, `storyTitle`, `storySubtitle`, `storyUserPrompt`, `characterName`, `characterDescription` (with `themeId`, `artworkStyleId`, `totalPages`, which already have them). In the environment, `approvalStoryId` and `pendingApprovalStoryId` both point at the one approval fixture. Tests never write these (true today: checked against the 01/12 export).
2. **A Xano function resets the fixtures, run by hand before a regression run.** `test/reset_fixtures` is a custom function with no API endpoint, run from the Xano editor (Run). It puts the approval fixture back to awaiting approval with one unread parents alert, checks the completed fixture is still Done and Pass, and soft-deletes leftover Draft stories on the test account. It replaces the manual reset before folder 7.

## Why

The 01/12 runner failures came from collection variables with no initial value (blanked by an import with Replace, as the test-suite doc warns) and from the approval fixture being left approved by the previous folder 7 run. Mapping the 01/12 export showed no test writes a fixture variable, so the fix is initial values plus a reset of the one fixture folder 7 changes.

A seed **endpoint** was considered first and dropped: [[avoid-recreating-removed-endpoints-for-testing]] forbids write or simulate endpoints in any group that ships to production, and `v1` is the only (live) branch ([[backend-xano]]). A function with no endpoint adds nothing to the API.

## Alternatives considered

- **Seed endpoint in a `test` API group,** called by a Postman folder 0: automatic, but breaks the decision above and the two-group rule ([[consolidate-xano-api-groups-into-app-and-webhooks]]). Revisit once the dev branch exists ([[use-xano-branches-for-dev-and-prod]]).
- **A separate Xano test data source:** full isolation; plan-dependent. Revisit before launch.

## Trade-offs accepted

The reset is one manual click before a run. Folder 7's setup check (7A-2) already stops the folder cleanly if the reset was skipped.

## Workflow detail

Before a regression run: Xano → Functions → `test/reset_fixtures` → Run. Then the Collection Runner. To change a fixture, change its env var in Xano (`fixture_completed_story_id`, `fixture_approval_story_id`) and the matching Postman initial value.

## Related notes

- [[test-suite]]
