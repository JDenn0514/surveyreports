# perf(export): stop copying the workbook on every openxlsx2 call

**Date**: 2026-12-03
**Branch**: perf/crosstab-workbook-copies

## Changes

- Call the openxlsx2 R6 methods (`wb$add_data()`, `wb$set_cell_style()`,
  `wb$merge_cells()` and others) in place of the `openxlsx2::wb_*()`
  functions. Each `wb_*()` function runs `wb$clone(deep = TRUE)` first, so
  every cell and style write copied the whole workbook. A profile with
  `Rprof` put the copies at 37–45% of an `export_crosstab()` call.
- Add `.save_workbook()` to `R/export-utils.R`. Both export functions save
  through it. When the zip package is installed, it sets
  `openxlsx2.no_utils_zip` and `openxlsx2.no_bsdtar` for that one save, so
  openxlsx2 uses `zip::zip()` and does not start an external zip program.
  `.zip_available()` holds the check, so a test can mock it.
- Add two tests in `tests/testthat/test-export-topline.R` for the two
  branches of `.save_workbook()`.

No exported function, argument, cell value, or snapshot changes. 53
workbooks (both export functions, four designs, nine crosstab and four
topline option sets, a collection) have byte-identical XML parts before and
after. Only the zip container bytes differ.

Time per call on Windows, `make_all_designs(seed = 42)`, banner `group`:

| Call | Before | After |
|---|---|---|
| crosstab, q1 | 1.3–1.4 s | 0.6–0.8 s |
| crosstab, bat_1:bat_3 | 2.2–3.2 s | 1.0–2.1 s |
| crosstab, sata_a:sata_c | 1.3–1.7 s | 0.7–1.1 s |
| crosstab, stacked | 1.3–1.5 s | 0.6–0.8 s |

The nonprob design stays the slowest: surveycore formats its
`surveycore_warning_nonprob_srs_fallback` warning once per cell. That fix
belongs in surveycore.

## Files Modified

- `R/export-crosstab.R` — R6 method calls; save through `.save_workbook()`
- `R/export-topline.R` — R6 method calls; save through `.save_workbook()`
- `R/export-utils.R` — R6 method calls; new `.save_workbook()` and
  `.zip_available()`
- `tests/testthat/test-export-topline.R` — two tests for `.save_workbook()`
- `changelog/perf-crosstab-workbook-copies.md` — new; this file
