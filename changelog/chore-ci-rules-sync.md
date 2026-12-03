# docs(pipeline): describe the CI setup from #44, #45 and #46

**Date**: 2026-12-03
**Branch**: chore/ci-rules-sync

## Changes

- `.claude/rules/github-strategy.md`: the Quick Reference CI row said
  "R-CMD-check required on `main` and `develop`; all PRs". It now points
  to a new **CI** section. That section has a table of the jobs each event
  runs, and notes on the macOS release-only rule, the `develop` push, the
  docs-only skip, the concurrency group, and the badge.
- `.claude/agents/shipper.md`: the required-check note listed five
  R-CMD-check jobs for every PR. It now lists four for a PR into
  `develop`, and macOS for a release PR into `main`.

## Files Modified

- `.claude/rules/github-strategy.md`
- `.claude/agents/shipper.md`
- `changelog/chore-ci-rules-sync.md` — this file.
