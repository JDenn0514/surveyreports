# chore(ci): check macOS on release PRs into main

**Date**: 2026-12-03
**Branch**: chore/ci-macos-release-gate

## Changes

- After #44, no PR ran the macOS job, release PRs included. macOS ran
  only after code was already on `develop` or `main`.
- `R-CMD-check.yaml` now runs these jobs:
  - PR into `develop`: Windows and the 3 Ubuntu jobs.
  - Release PR into `main`: all 5 jobs. macOS must pass before a release.
  - Push to `main`: all 5 jobs, on the commit that gets the tag.
  - Push to `develop`: no R-CMD-check run. Each PR into `develop` already
    ran the check on the same code.
- The four `exclude` entries that #45 added for pushes to `develop` are
  removed. The push trigger no longer lists `develop`.
- `test-coverage.yaml` is not changed. It still runs on push to `develop`,
  because Codecov compares each PR's coverage with that upload.
- The R-CMD-check badge in `README.Rmd` and `README.md` shows runs on
  `main` (`?branch=main`). The default branch is `develop`, which now has
  no R-CMD-check push runs, so the old badge would go stale.

In the full run history (53 runs), the macOS job never failed while the
other jobs passed. The package has no compiled code.

## Files Modified

- `.github/workflows/R-CMD-check.yaml` — push trigger, `exclude`,
  comments.
- `README.Rmd`, `README.md` — badge URL.
- `changelog/chore-ci-macos-release-gate.md` — this file.
