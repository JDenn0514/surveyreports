# chore(ci): stop macOS queue cancellations and run CI on develop

**Date**: 2026-12-03
**Branch**: chore/ci-macos-queue

## Changes

- The macOS R-CMD-check job was cancelled five times between 2026-11-04
  and 2026-12-02. In each case GitHub assigned no runner, no step ran,
  and the job stopped after 15 minutes. The job annotation reads "The job
  was not acquired by Runner of type hosted even after multiple attempts"
  and notes capacity limits on macOS arm64 runners. The package code is
  not the cause.
- `R-CMD-check.yaml` excludes the macOS job on `pull_request` events.
  macOS still runs on each push to `main` and `develop`.
- All three workflows get a `concurrency` group. A new push to a PR
  cancels the older run on that PR. Pushes to `main` and `develop` are
  never cancelled.
- `R-CMD-check.yaml` and `test-coverage.yaml` run on push to `develop`
  in place of `master`. Before this change, a merge into `develop` ran
  no check. `pkgdown.yaml` keeps its `main` trigger, because a push
  there deploys the site.

## Files Modified

- `.github/workflows/R-CMD-check.yaml` — concurrency, macOS exclude on
  PRs, push trigger.
- `.github/workflows/test-coverage.yaml` — concurrency, push trigger.
- `.github/workflows/pkgdown.yaml` — concurrency.
- `changelog/chore-ci-macos-queue.md` — this file.
