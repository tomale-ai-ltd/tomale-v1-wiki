---
date: 2026-12-18
source: claude
feature: IP-10 Xano Session A (image gateway cut-over)
---

# Session A: A0 to A8 built, A9 drafted (17/12 evening to 18/12 01:00)

## What was done
- A0 spikes passed: the signer returned a CloudFront signed URL; the callback check returned valid for a signed Postman request, INVALID_SIGNATURE for a tampered body and STALE_TIMESTAMP for an old timestamp. The earlier failure was the Postman secret saved as an environment variable, not a collection variable. The debug fields were removed afterwards.
- A2 schema published (dispatched status, gateway_batch_id, image_s3_key, cover_image_s3_key, executor_runs.gateway_result). token_usage and the data models type needed no change.
- A3 records entered by hand: page and cover gateway v2.0 (copies of the live prompt templates plus the 85% centre line; vertex, gemini-3.1-flash-image, 3:2, 2K, route tomale_gateway; is_default false) and tomale_moderation_image_v_1_0 (is_default true).
- A4 gateway/build_image_job (3/3 tests), A5 gateway/dispatch_image_jobs, A6 gateway/route_active plus orchestrator and worker tick changes, A7 POST /image_jobs/result, A8 two one-line edits. Xano AI was down (Google AI Studio spend cap), so Claude wrote A5 to A9 in XanoScript; drafts are in Project/Plan/image-pipeline/xano-drafts/.
- Live orchestrator and tick were diffed against the 13/12 mirror before replacing: identical.
- Gateway PR #37 merged and Deploy dev passed: dev callbacks now go to https://api.tomale.ai/api:4VKKfywG/image_jobs/result. The smoke reads outcomes from the ledger.
- Worker ticks after A6 ran clean (gateway_jobs: 0, switch off).

## Decisions
- A4 picks the gateway record by route, not by is_default (the gateway records stay non-default until A13). Characters without a picture are kept with a null URL. Deleted characters are kept, matching the OpenAI executor.
- A5: a 400 from the gateway is terminal; 401, 503, other statuses and network errors retry. A job that fails to build fails on its own; the rest of the batch still goes.
- A6: the orchestrator claims a new story's page and cover jobs and sends the whole book at once; the 5-minute tick is the safety net. Gateway jobs skip the tick's attempt increment (dispatch owns attempt).
- A8 option A (Kyle): story_completion_check also needs a cover (cover_image or cover_image_s3_key) before Done, because the gateway no longer guarantees the cover lands first.
- Postman gateway tests are folder 10 (folder 9 is make-a-story 011).

## Open
- Before launch: a story whose page or cover ends error_terminal stays In Queue for ever. Needs a failed state, a parent alert and possibly a refund.
- artwork style status default "Essential" is not an allowed value (Xano checker warning; existing).
- 005 quickstart still says the dev callback is the sink (cosmetic).
- Google AI Studio spend cap blocks Xano AI.

## Next
- A9: sync and pull the Xano mirror so Claude can diff the five live targets, snapshot, then paste in the order in xano-drafts/README.md.
- Then A10 test dispatch, A11 Postman folder 10, A12 end to end, A13 switch on.
