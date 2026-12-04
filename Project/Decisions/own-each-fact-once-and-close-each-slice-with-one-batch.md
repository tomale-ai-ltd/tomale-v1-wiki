---
type: decision
title: own-each-fact-once-and-close-each-slice-with-one-batch
project: tomale-rn-v1
status: accepted
date: 2026-12-04
related:
  - "[[knowledge-architecture]]"
  - "[[operating-model]]"
  - "[[add-propose-only-reconcile-and-staleness-automations]]"
  - "[[adopt-order-of-authority-for-project-knowledge]]"
affects:
  - "[[knowledge-architecture]]"
  - "[[operating-model]]"
  - "[[agent-context-sync]]"
  - "[[security-model]]"
  - "[[backend-xano]]"
  - "[[test-suite]]"
  - "[[roadmap]]"
  - "[[CURRENT]]"
  - Daily knowledge pipeline (vault v3)
  - Weekly staleness check (vault v3)
features:
  - X-process
---

# Decision: own-each-fact-once-and-close-each-slice-with-one-batch

## What we decided

Kyle, 04/12, after the post-011 documentation refresh grew too large:

1. **One home per kind of fact, and canonical docs hold rules, intent and flow shape, not as-built inventories.** Endpoint-level detail lives in the code (Xano mirror, OpenAPI, data model) and the slice's spec; PRDs hold product intent without endpoint names; architecture notes describe stages, not function internals; test-suite holds how to run, switches, fixtures, gaps and the last run, and the Postman collection holds the requests.
2. **The daily pipeline applies pending updates Kyle has approved** (Kyle: "I won't approve things I don't want to be applied"), sets them `applied`, and marks a repo-sync item `applied` when a commit carrying its id is on the app repo's `main`. Approving stays Kyle's.
3. **The security-model endpoint matrix is generated from the Xano mirror** by a script the pipeline runs. The mirror still needs a manual `git pull` after publishing (the launchd job pulls at 17:30 on weekdays).
4. **The weekly check is change-driven, not age-driven:** it flags a doc when an accepted decision that affects it is newer than its `last_verified`, or when the generated matrix shows endpoints that the docs' rules don't cover. The six age-based "re-verify PRD" items of 01/12 are closed without action.
5. **Progress and velocity live in the launch tracker only.** The roadmap keeps scope, order and estimates, with one status line per milestone; its velocity log (§8) goes.
6. **Slice close-out replaces documentation refreshes:** at merge, Claude writes one close-out raw note (what differed from plan, new codes, env vars, rules, risks), proposes PUs only for docs whose rules, intent or flow shape changed, and queues the repo-sync batch for the next slice. Kyle approves once.
7. **The Claude Project syncs only open queue items** (proposed or approved PUs, queued or approved RS items), not applied or rejected ones.

## Why

The post-011 refresh needed two handover notes, re-verification of both, and edits to about fifteen docs, because 24 approved updates had not been applied (the oldest from 24/11), several canonical docs copied as-built detail that every slice changes, facts from a slice stayed in the chat until its end, and the age-based weekly check created work for untouched docs. That slows development and scoping, which the knowledge architecture was built to prevent.

## Alternatives considered

- Keep the manual apply step and do it at the start of each chat: the backlog shows it doesn't happen reliably.
- Drop the endpoint matrix and point to the mirror and OpenAPI: rejected; the pre-launch endpoint inventory needs a table.

## Trade-offs accepted

- The pipeline now edits canonical docs, but only to apply what Kyle approved; an applied item can be reverted from git (Obsidian Git).
- The generated matrix is only as fresh as the last mirror pull.

## Workflow detail

Changes to [[knowledge-architecture]] §2, §3.2, §10 and §11 and to [[operating-model]] §1.2, §2, §3.1 and §3.4 are proposed in the PUs of 04/12; both scheduled tasks are updated to match.

## Related notes

knowledge-architecture, operating-model, add-propose-only-reconcile-and-staleness-automations, 2026-12-04-claude-011-doc-refresh-handover
