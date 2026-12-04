---
date: 2026-12-04
source: cursor
branch: repo-sync/2026-12-04
feature: repo-sync/2026-12-04
---

# Repo-sync batch before 012: constitution, typed 011 requests, signed-URL rule

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-rn-test/pull/42 on `repo-sync/2026-12-04`. GitHub `test` check passed (1m35s, run 47386194342).
- `0660cc39ac24fbe1ff04101637b494260e422945` RS-2026-12-04-01: constitution 1.6.4 → 1.7.0 (`STORY_NOT_READY`, `copy.md` wins over `spec.md`, typed client). `tomale-api.mdc` lists the same 35 live codes and both rules.
- `d0a567ce6bf0cd3fea9f9720833dea21187ce1ec` RS-2026-12-03-01: 011 story-creation calls go through `api/typed.ts`. `.tests/request-contract.test.ts` checks those bodies and queries against `api/openapi/xano.yaml`. Dropping `instant_stories_id` from the page_text call fails typecheck and the test (checked, then restored).
- `34219eb8964f48e36317c61371b827085eda4573` RS-2026-12-01-01: signed image URL rule in `tomale-api.mdc` only. No app code.
- RS-2026-12-04-02: no commit. `pnpm update:openapi` and `pnpm update:datamodel` did not change `xano.yaml` or `data-model.md`.

## Decisions
- Kyle asked for this approved batch, one branch, one commit per item, and to report anything in the OpenAPI diff beyond the note's fields before committing.
- Cursor did not commit RS-2026-12-04-02. The live export still types `GET /auth/me` `user` as a string and leaves `GET /instant_stories` and `GET /instant_stories/{id}` as empty objects, so `plan_level`, `subscription_active`, draft `user_prompt`, and `phonics` are not fields the export covers. They stay on the overlay. `GET /themes` already matches the explicit output list. The only file change was `api/client.ts` formatting from codegen; that was discarded.
- Kyle scoped the typed-client code to the 011 story-creation calls. The rest of the app still uses the plain Axios client. The typed-client rule text is in the constitution commit, because that item copies it into `tomale-api.mdc`.
- Kyle said the signed-URL app change is a 012 task, not this batch. Cursor added the rule only.

## Open questions / blockers
- Does Kyle want a hand edit of the story-list overlay so the Draft branch includes `user_prompt`, given the export still cannot type that stack response? Not done here.

## Next
- Kyle reviews PR 42. The daily pipeline raises the constitution fingerprint; Kyle sets that pending update applied once the lists match.
- 012 plan: refetch-or-retry when a signed image URL fails to load. Native URLs still have to work until M9.
- Later: move the rest of the app's requests onto `api/typed.ts`.
