# feat(export): house style B1 on the crosstab sheets and the About sheet

**Date**: 2026-11-30
**Branch**: feature/house-style

## Changes

Ticket 06 of `plans/tickets/export-metadata/README.md`. Every crosstab
question sheet, under both layouts, and the `"About"` sheet of both export
functions take house style B1 (spec 3.21). No cell value, row, column,
sheet name or argument changed. The `"Topline"` sheet keeps its old look:
ticket 07 styles it.

### `R/export-utils.R`

- New `.build_house_style()`: the one definition of every colour, font
  size, fill, alignment, number format, border, column width and row-height
  constant of spec 3.21. It is the only place in `R/` that holds a colour.
- New `.build_row_height()`: the formula of spec 3.21.6 for one cell of a
  merged row.
- New `.write_block_style()`: styles one block from a layout record. It
  builds one record per cell (element, fill, number format, four borders),
  applies the rules in the order of the spec tables, and sets the heights of
  the computed rows and the two fixed rows. Two helpers sit under it:
  `.apply_block_style()` sets one complete cell style per distinct record
  with `wb_set_cell_style()`, and `.register_cell_style()` registers that
  style once per workbook. No font, fill or border is layered.
- `.build_workbook()` sets the base font to Calibri 11, `FF000000`, with no
  theme scheme, and adds `"About"` with `grid_lines = FALSE`.
- `.write_cover_sheet()` writes column B at 90 and styles each block as a
  small table. The bold calls are gone; a row role (`heading`, `body`,
  `term`) replaces the `bold` column. On a collection, or when a single
  design has no survey block, the `Key` / `Value` row is a block of one
  heading row.
- `.write_sample_size_rows()` writes values only. Its font call is gone.

### `R/export-crosstab.R`

- Every `wb_add_worksheet()` call passes `grid_lines = FALSE`.
- `.render_block_preamble()` gains `freeze_cols`. The pane now freezes
  column A, or columns A and B on a battery sheet and on a stacked sheet
  that holds a battery. `export_crosstab()` passes the value per sheet.
- `.render_block_preamble()` and `.render_block_footer()` return the
  block's layout record beside `wb` and `next_row`. Each route adds its
  estimate rows, stripe numbers, variance rows and item-label rows, and
  calls `.write_block_style()` once, after the footer, through the new
  `.style_crosstab_block()`.
- `.render_block_footer()` merges each withheld line across the block.
- `.write_estimate_cell()` writes both runs of an interval cell with the
  fonts of the house style: Calibri 11 black, then Calibri 9 `FF595959`.
- New `.sheet_col_widths()` gives the widths of a sheet's columns from the
  house style. `.write_sheet_columns()` sets them and no longer wraps
  column A.
- `.style_estimate_rows()` is deleted. Its wrap and its 30-point rows moved
  into `.write_block_style()`, with the heading row's wrap and height and
  the battery `Response` wrap.

## Readings the spec leaves open

- On the About sheet, the heading row's bottom rule is applied after the
  box, so a heading row keeps its navy rule when its block has no body row
  (a wave with no keys, or the standalone `Key` / `Value` row).
- The custom number format `#,##0` is registered as a custom format with
  that code, not as built-in format 3. The stored format code is the same.

## Tests

- New `tests/testthat/helper-house-style.R`: the style readers and
  `expected_height()`, written from spec 3.21.6. It gives 21, 18, 19 and 34
  for the four one-line and two-line minimums of the spec.
- `tests/testthat/test-export-crosstab.R`, new section 36: XY-01 to XY-24,
  each on the four designs of `make_all_designs(seed = 42)`.
- `tests/testthat/test-export-topline.R`, new section 19: TY-10 on the
  two-wave collection of TC-05.

Existing tests changed:

- "writes the About sheet with no merged cell and two stored widths":
  column B is 90, not 12 (spec 3.21.2).
- XB-03: the sample-size labels are left out of the column A wrap check,
  because they do not wrap (spec 3.21.3, XY-06). The check that an estimate
  cell does not wrap is deleted (v0.24.0 text).
- XB-04: the top-left cell of the pane is in column B (spec 3.21.3).
- XB-10: asserts the height half alone (v0.24.0 text).
- XB-11, XB-12: the pane holds `topLeftCell="B7"`, `ySplit="6"` and
  `xSplit="1"`.
- XB-13: asserts the widths and the battery wrap alone (v0.24.0 text).

Snapshots moved: none. No number changed. Full suite: 517 blocks, 16538 expectations, 0 failures, 0 errors, 0 warnings, 0 skips.

## Files Modified

- `R/export-utils.R` - the three house-style helpers, the base font, the
  About sheet style and width, values-only sample-size rows
- `R/export-crosstab.R` - gridlines, freeze columns, layout records, the
  block style call, merged withheld lines, house-style rich text
- `tests/testthat/helper-house-style.R` - new
- `tests/testthat/test-export-crosstab.R` - section 36 and the edits above
- `tests/testthat/test-export-topline.R` - section 19
- `changelog/feature-house-style.md` - this file

## Decisions

- XY-24 also says the response rows store no height. Its call sets
  `variance = "se"` at the default `variance_display = "cell"`, where spec
  3.16 and 3.21.6 fix an estimate row at 30 points (as XB-09 and XY-16
  assert). The user decided on 2026-12-01 to follow the spec: the estimate
  rows stay at 30, and XY-24 does not assert that clause.

## Open

- `.write_base_note()` keeps its italic font call, because the topline also
  calls it. On a crosstab the block style replaces it. Ticket 07 removes it.
