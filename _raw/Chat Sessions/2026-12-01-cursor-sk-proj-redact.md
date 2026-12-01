---
date: 2026-12-01
source: cursor
branch: fix/ref-mime-types
feature: 002-eval-harness
---

# Redact sk-proj- OpenAI keys in sanitize_error_message

## What changed
- PR #4: OpenAI key regex in `eval/errors.py` now `sk-[A-Za-z0-9_-]{10,}`; test with `sk-proj-…` string. Pushed.

## Decisions
- None beyond Kyle’s requested pattern.

## Open questions / blockers
- None.

## Next
- Stopped.
