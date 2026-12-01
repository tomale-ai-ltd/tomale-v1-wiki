---
type: decision
title: "classify-cloud-commands-by-position-and-fail-closed-in-the-guard"
project: tomale-rn-v1
status: accepted
date: "2026-11-26"
related:
  - "[[2026-11-26-002]]"
  - "[[build-image-infrastructure-in-a-cursor-terraform-repo]]"
  - "[[deny-secret-returning-cloud-reads-in-the-guard]]"
affects:
  - "tomale-image-gateway guard rails (`tests/guard/`, PR #1)"
features:
  - X-security
  - X-process
---

# Decision: classify-cloud-commands-by-position-and-fail-closed-in-the-guard

## What we decided

The gateway repo's agent guard classifies aws, gsutil, bq and gcloud commands by the position of their verbs, not by whether a read verb appears anywhere in the arguments. Unknown or unparseable cloud commands are denied. Kyle: the Cloud Run group `run` is not mutating when a later positional is a read verb (`run services describe` is a read).

## Why

The earlier rule treated a read verb anywhere in argv as an allow, which left loopholes; two guard loopholes were found and fixed in review of PR #1 (`186d96b`).

## Alternatives considered

The earlier "read verb anywhere means allow" rule, replaced by this one.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Cursor agents in the gateway repo can run read-only describe/list/get cloud commands; anything mutating or unrecognised is blocked. Loophole deny cases and normal read allow cases live in `tests/guard/`. Kyle checked that the guard also applies in the multi-folder Cursor workspace (`terraform destroy -help` was blocked), so one workspace is fine.

## Related notes

[[2026-11-26-002]], [[build-image-infrastructure-in-a-cursor-terraform-repo]], [[deny-secret-returning-cloud-reads-in-the-guard]], [[ip-04-cursor-brief]]
