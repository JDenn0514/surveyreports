# chore(ci): run only the macOS job on pushes to develop

**Date**: 2026-12-03
**Branch**: chore/ci-macos-develop-only

## Changes

- After #44, a merge into `develop` ran all 5 R-CMD-check jobs again.
  The PR run had already passed 4 of them on the same code. Only the
  macOS job was new.
- `R-CMD-check.yaml` now runs each job once per change:
  - PR: Windows and the 3 Ubuntu jobs.
  - Push to `develop`: macOS only.
  - Push to `main` (release): all 5 jobs.
- `test-coverage.yaml` still runs on push to `develop`. Codecov compares
  each PR's coverage with the latest upload from `develop`.

## Files Modified

- `.github/workflows/R-CMD-check.yaml` — four `exclude` entries for
  pushes to `develop`; updated comments.
- `changelog/chore-ci-macos-develop-only.md` — this file.
