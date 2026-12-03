# test(export): cut the full test run from about 45 minutes to 4.5

**Date**: 2026-12-02
**Branch**: test/suite-speed

## Changes

- Timings on the 8-core Windows development machine:

  | Run | Before (`develop`) | After |
  |---|---|---|
  | `devtools::test()` | about 45 min (serial, under the profiler) | 4.5 min (12 test processes) |
  | Gate 2, tests and covr | 40 min 38 s | under 6 min 40 s |
  | All gates | not run | 6 min 40 s |
  | Expectations | 16,538 | 9,795 |
  | Coverage | 99.73% | 99.73% |

- A profile showed that 87% of the crosstab test time is inside
  `export_crosstab()`. `make_all_designs()` took 0.6% and the style readers
  took less than 1%. The gains come from running files at the same time and
  from writing fewer workbooks.
- `test-export-crosstab.R` is split by section into 14 files, and parallel
  testthat is on. `Config/testthat/start-first` starts the slowest files
  first. The fixtures and readers of the crosstab tests move to
  `helper-xtab.R`. The snapshots move with their tests and are unchanged.
- `make_all_designs()` builds the four designs once per test process. A
  later call also puts back the RNG state that the first build left.
- `xt_shared()` writes a workbook once per test process for each distinct
  call: the same design, arguments and options. A later call with the same
  inputs takes a copy of the saved file, and the warnings and messages of the
  first call are signalled again.
- Layout, style and text checks run on taylor alone (111 blocks). Numbers,
  counts, effective n, withholding, two-phase rows and missing-data handling
  stay on all four designs. A new table-shape test checks that every design
  writes a table with the same sheets, rows, columns, column A labels and
  heading rows as taylor.
- `setup-zip.R` makes openxlsx2 zip each workbook with the zip package
  inside the R process, not with the Rtools `zip.exe`. Before this change, 3
  of 6 parallel runs stalled with one test process at full CPU. No run has
  stalled since the change. The cause is not proven.
- `run-gates.sh` sets `TESTTHAT_CPUS` to the number of logical cores, at
  most 12. The two CI workflows set it to 4.
- `.claude/rules/testing.md` states which checks run on all four designs.
  The tester agent, the spec draft stage and the artifact schemas follow
  the same rule.

## Files Modified

- `DESCRIPTION` — turns on parallel testthat and lists the slow files to start first.
- `tests/testthat/test-export-crosstab.R` — removed; split into the 14 `test-export-crosstab-*.R` files.
- `tests/testthat/test-export-crosstab-*.R` — the crosstab tests by section, with 111 blocks on taylor alone and the new table-shape test in the core file.
- `tests/testthat/_snaps/export-crosstab-*.md` — the crosstab snapshots, split to match the test files.
- `tests/testthat/helper-xtab.R` — new; the crosstab fixtures and readers, and `xt_shared()`.
- `tests/testthat/helper-test-data.R` — `make_all_designs()` keeps the designs of each seed.
- `tests/testthat/setup-zip.R` — new; makes openxlsx2 zip in the R process during the tests, when the zip package is installed. `zip` is added to `Suggests`.
- `.claude/scripts/run-gates.sh` — sets `TESTTHAT_CPUS` for the tests and coverage gate.
- `.github/workflows/R-CMD-check.yaml`, `.github/workflows/test-coverage.yaml` — set `TESTTHAT_CPUS: 4`.
- `.claude/rules/testing.md` — the cross-design rule, the table-shape test and the split crosstab files.
- `.claude/agents/tester.md`, `.claude/skills/spec-workflow/references/stage-1-draft.md`, `.claude/skills/pipeline-shared/references/artifact-schemas.md` — follow the new cross-design rule.
