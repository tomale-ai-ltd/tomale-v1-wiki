---
type: decision
title: "deny-secret-returning-cloud-reads-in-the-guard"
project: tomale-rn-v1
status: accepted
date: "2026-11-26"
related:
  - "[[2026-11-26-002]]"
  - "[[classify-cloud-commands-by-position-and-fail-closed-in-the-guard]]"
  - "[[use-no-service-account-keys-on-gcp]]"
affects:
  - "tomale-image-gateway guard rails (`tests/guard/`, PR #1)"
features:
  - X-security
---

# Decision: deny-secret-returning-cloud-reads-in-the-guard

## What we decided

Kyle: cloud reads that return secrets stay denied even when they match the guard's read-shaped allow rule. The gateway guard denies aws secret and credential `get-*` operations, gcloud auth token prints and `gcloud secrets versions access` (`18fb995` on PR #1, with a test for each).

## Why

Not discussed in session notes beyond the rule itself: these commands look like reads but would put secrets and credentials in an agent's context.

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

An agent in the gateway repo can't read a secret value or print a token; Kyle does that himself when it's needed.

## Related notes

[[2026-11-26-002]], [[classify-cloud-commands-by-position-and-fail-closed-in-the-guard]], [[use-no-service-account-keys-on-gcp]]
