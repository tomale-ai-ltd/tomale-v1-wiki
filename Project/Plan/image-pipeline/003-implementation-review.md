---
type: review
title: "003 early slice: implementation review"
project: tomale-rn-v1
date: 2026-12-03
reviewer: Claude
subject: "tomale-image-gateway 003-feature-003-early (uncommitted working tree, 03/12 19:06)"
related:
  - "[[ip-08-09-early-slice-brief]]"
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
---

# 003 early slice: implementation review

Reviewed the working tree: the app, providers/cloud_tts.py, infra/ and the three workflows. Tests pass (184) but use fakes; the problems below are in the parts tests can't see.

Note: the implementation is **not committed** (17 untracked or modified paths). Commit it on the branch first.

## Must fix before Kyle applies anything

1. **Terraform has no remote state.** The `backend "gcs"` block in `envs/*/versions.tf` is commented out, so CI applies use throwaway local state and would try to recreate everything on every run. Configure the gcs backend with `-backend-config` (bucket per env from a repo variable, prefix `envs/<env>`).
2. **PR workflows can deploy to prod.** WIF `workloadIdentityUser` is granted to any workflow in the repo (any branch, any PR), and the PR plan job authenticates as the full **deploy** service account. A pushed branch, including one from an agent, could change a workflow to run apply or a mutating gcloud command, which bypasses the agent guard.
   - Add a read-only **plan** service account per project (viewer roles plus state bucket read), used by PR workflows.
   - Bind the deploy SA only to `attribute.ref == refs/heads/main` (dev) and, for prod, to `assertion.environment == 'production'` (map `attribute.environment`).
3. **The deploy SA can't run the main stage.** Missing roles: create service accounts (`iam.serviceAccountAdmin`), set project IAM (`resourcemanager.projectIamAdmin`), create secrets (`secretmanager.admin`), create Artifact Registry repos (`artifactregistry.admin`). It also has project-wide `secretAccessor` and `storage.objectAdmin`, which it doesn't need: scope storage to the state bucket.
4. **Prod promotion can't pull the image.** The image is in the **dev** project's registry, and prod has no access. Copy the image by digest into the prod registry in `promote-prod` (or grant prod's Cloud Run service agent reader on the dev repo; copying is cleaner). Also deploy by **digest** (`@sha256:…`), not the mutable `sha-…` tag, and stop pushing `latest`.
5. **The PR plan for prod uses the dev identity.** The matrix uses `vars.GCP_WORKLOAD_IDENTITY_PROVIDER` / `GCP_DEPLOY_SERVICE_ACCOUNT` for both envs. Use per-env variables.
6. **The TTS call blocks the server.** `synthesize_speech` is a blocking call inside an `async` route, so one slow Google call freezes every request on that instance, including health checks. Run it in a thread (`run_in_threadpool`) or make the route a plain `def`.

## Should fix

7. **One TTS client per instance, not per request.** Creating it each time adds connection and auth setup to every page.
8. **Timeout on the Google call** (e.g. 30 s, under the 60 s Cloud Run limit).
9. **Classify retryable errors by exception type** (`ResourceExhausted`, `ServiceUnavailable`, `DeadlineExceeded`, `InternalServerError` → retryable; `InvalidArgument` and `PermissionDenied` → not), not by string matching. Log the gRPC code (never the text).
10. **The HMAC secret is replicated globally** (`replication { auto {} }`). Use user-managed replication in `europe-west2`, so story-related secrets stay in the region.
11. **Runtime SA `secretAccessor` is project-wide.** Bind it on the one secret only, as the brief says.
12. **GET routes skip HMAC entirely, and FastAPI's `/openapi.json` is public.** Set `openapi_url=None` and skip HMAC only for the exact `/v1/health` path, not all GETs.
13. **A non-ASCII signature header gives a 500** (`compare_digest` raises). Treat it as `INVALID_SIGNATURE`.
14. **Secret rotation isn't refreshable.** It's loaded once at start-up. Either add a periodic refresh (e.g. every 10 minutes) or document that rotation = new revision, and correct the spec wording.
15. **checkov runs with `--soft-fail`.** The brief requires it clean. Make it hard-fail with explicit, commented suppressions.
16. **The state bucket has no `public_access_prevention = "enforced"`.**
17. **The tflint install pipes a script from `master`.** Pin a version (e.g. `terraform-linters/setup-tflint` with a fixed version).
18. **The dev smoke test keeps a second copy of the HMAC secret in GitHub.** Read it from Secret Manager in the workflow instead, so there's one source.
19. **Dockerfile:** run `.venv/bin/uvicorn` directly rather than `uv run` at start-up.

## Fine as is

- Body-size check, then HMAC on the raw body, then replay; `timestamp + "." + body`; constant-time compare; 5-minute window; fail closed when the secret is empty.
- Voice allowlist; `VOICE_NOT_ALLOWED`; Unicode character count; cost formatted to 6 dp; billing headers only on 200; text is never logged (fingerprint only).
- EU endpoint override; MP3, 44,100 Hz, speaking rate 0.9, volume -5 dB in `AudioConfig`.
- Cloud Run min 0, max 5, concurrency 10, timeout 60 s; prod promotion behind the `production` environment.
- Bootstrap WIF attribute condition locked to the repo; no service account keys anywhere.
