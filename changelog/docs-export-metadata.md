# docs(export): help pages of export_crosstab() and export_topline()

**Date**: 2026-12-03
**Branch**: docs/export-metadata

## Changes

Ticket 08 of `plans/tickets/export-metadata/README.md`, the last ticket.
The roxygen of both export functions now describes the behavior of
tickets 01 to 07 (spec v0.29.0, sections 7.1, 7.2 and VIII). No R
expression, cell value or snapshot changed.

Both help pages now meet the Tier 4 (dispatcher) rule of
`.claude/standards/function-documentation.md`.

### `R/export-topline.R`

- `@param design` names four constructors, with
  `surveycore::as_survey_nonprob()`.
- `@param vars` says that the question structure decides the block shape,
  and names the design-column error, the role drop, the all-NA drop and the
  abort when every column is dropped.
- `@param base_notes` adds the `universe` fallback, the unanimity rule for
  a group and for a collection, and that a caller entry always wins.
- New `@details`: the role guard and the base-note lookup, the three render
  routes, once-per-group rendering, and the collection path.
- New `@section Workbook Layout`: the `"About"` and `"Topline"` sheets, the
  row order of the single-response block, the select-all and battery
  blocks, and the two facts that differ from `export_crosstab()`.
- `@returns` names the `"About"` and `"Topline"` sheets.
- `@seealso` adds `export_crosstab()` and
  `surveycore::classify_question_type()`.
- `@param variance` already said that the value has no visible effect yet.
  It is unchanged.

### `R/export-crosstab.R`

- `@description` says that `surveycore::classify_question_type()` selects
  the render route and that `layout` chooses the sheet arrangement.
- `@param design` names four constructors.
- `@param vars` and `@param banner` name the role rule, the design-column
  error and the all-dropped aborts. `@param banner` adds the two label
  aborts of spec 3.7 and the `interactions` abort.
- `@param layout` lists both values and what each writes.
- `@param interactions` says that `min_eff_n` applies to a crossed cell.
- `@param base_notes` adds the `universe` fallback and the unanimity rule.
- New `@details`: the role guard and the withholding step, then the three
  render routes.
- New `@section Workbook Layout`: the `"About"` sheet and its three blocks,
  the two layouts, the column groups, and the row order of spec 3.16.
- `@returns` names the `"About"` sheet and describes the percentage
  strings, the sample-size rows, the Total column, and the removed `N`
  column and `100%` row.
- `@seealso` adds `surveycore::classify_question_type()`.

The `@param` entries of `min_eff_n`, `variance`, `variance_display`,
`sample_size_display`, `show_ess`, `withheld_note`, `total_label`, `na.rm`
and `na_label` were written by the earlier tickets. Each was checked and is
unchanged. `@examples` stay in `\dontrun{}` (spec 1.3), and no
`@references` was added.

### `man/`

- `export_crosstab.Rd` and `export_topline.Rd` regenerated with
  `devtools::document()`.

## Notes

- `_pkgdown.yml` needs no change: no export was added.
- The `sed -n '/\\value{/,/^}/p'` command of spec VIII prints nothing in
  Git Bash on Windows. The same extraction with `awk` finds `About` in
  both `\value{}` blocks and `Topline` in the topline block.
