---
date: 2026-12-01
source: cursor
branch: fix/ref-mime-types
feature: 002-eval-harness
---

# Redact sk-proj- OpenAI keys in sanitize_error_message

## What changed
- OpenAI key regex in `eval/errors.py` now `sk-[A-Za-z0-9_-]{10,}`; test with `sk-proj-…` string.
- PR #4 was already merged (MIME only); follow-up is PR #6 (`c5f553b`). GitHub `test` green.

## Decisions
- Opened PR #6 after discovering #4 merge so GCP project + error_message + sk-proj land on main.

## Open questions / blockers
- None.

## Next
- Stopped.
