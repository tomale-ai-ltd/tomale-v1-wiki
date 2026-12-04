---
date: 2026-12-04
source: cursor
branch: main
feature: RS-2026-12-04-03
---

# Stopped the Renovate repo-sync: no declarative pnpm setting matches the lockfile

## What changed
- No commit and no PR. `main` is unchanged. Branch `repo-sync/2026-12-04-renovate` was not kept.
- RS-2026-12-04-04 was not started.

## Decisions
- Kyle required an exact lockfile: no package changes, and only the `pnpmfileChecksum` line may go. Otherwise stop before any other edit.
- pnpm 10.34.7 cannot delete `@legendapp/motion`'s `nativewind` peer from `pnpm-workspace.yaml`. `pnpm install` reapplies `package.json` `pnpm.overrides` over the workspace file. A workspace `overrides` entry with `:peer` was ignored, the pnpmfile was gone, and `nativewind@4.2.7` was installed.
- `package.json` `"@legendapp/motion>nativewind": "-"` does remove the peer. Resolved packages stay identical and `nativewind` stays out. The lockfile diff is not only the checksum: it also adds that overrides line. That fails the exact-lockfile gate, so Cursor reverted it.
- `packageExtensions` in this pnpm version merges onto the existing manifest and cannot delete a peer that is already declared.

## Open questions / blockers
- The note's fallback is to keep `.pnpmfile.cjs` and regenerate each Renovate PR's lockfile by hand. Kyle needs to say whether to do that for #35, #36 and #39, or to accept the extra overrides line and continue.

## Next
- Wait for Kyle. Do not edit the Renovate branches.
