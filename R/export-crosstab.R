#' Export a crosstab frequency table to an Excel workbook
#'
#' Produces a publication-quality crosstab frequency table for one or more
#' survey variables cross-tabulated against one or more banner variables,
#' written to a styled `.xlsx` workbook.
#' [surveycore::classify_question_type()] reads the resolved `vars` and
#' returns the question type (single-choice, SATA, or battery) that selects
#' the render route; no argument selects it. `layout` chooses the sheet
#' arrangement: one sheet per question group, or one `"Crosstab"` sheet.
#'
#' @param design A survey design object created by
#'   [surveycore::as_survey()], [surveycore::as_survey_replicate()],
#'   [surveycore::as_survey_twophase()], or
#'   [surveycore::as_survey_nonprob()]. A
#'   [surveycore::survey_collection] is **not** accepted; use
#'   [export_topline()] for wave-comparison (trend) output.
#' @param vars <[`tidy-select`][tidyselect::language]> Variable(s) to
#'   tabulate. Use bare column names (`q1`), `c(q1, q2)`, or tidyselect
#'   helpers such as `starts_with("q")`. A column that the design itself
#'   names (a weight, a cluster id, a stratum, an FPC, or a replicate
#'   weight) is an error. A column whose `role` metadata is `"weight"`,
#'   `"identifier"`, `"paradata"`, or `"free_text"` is dropped with one
#'   warning that lists every dropped column. A column with no non-missing
#'   value is dropped with a warning. When every selected column is dropped,
#'   the function stops with an error.
#' @param banner <[`tidy-select`][tidyselect::language]> Banner (column)
#'   variable(s). Each level of each banner variable becomes a column in the
#'   crosstab table, headed by its value label. Use bare column names or
#'   tidyselect helpers.
#'
#'   The role rule of `vars` applies here too: a column with a
#'   non-substantive `role` is dropped with a warning, and when every banner
#'   column is dropped, the function stops with its own error. A design
#'   column in `banner` is an error. Two label problems in a surviving banner
#'   column stop the function before any estimate runs:
#'   - one value label is mapped to two or more codes;
#'   - two or more observed codes carry no value label. Under
#'     `na.rm = FALSE`, missing values in the column count as one more
#'     unlabelled code.
#'
#'   An element of `interactions` that names a dropped banner column is an
#'   error.
#' @param file_name Path to the output `.xlsx` file. Must end in `.xlsx`.
#' @param layout One of `"per_question"` (default) or `"stacked"`. The sheet
#'   arrangement. `"per_question"` writes each question, or each SATA or
#'   battery group, on its own sheet, named for its first variable.
#'   `"stacked"` writes every block on one sheet named `"Crosstab"`, with one
#'   blank row between blocks. It does not change the render route.
#' @param interactions Optional list of character vectors. Each element
#'   names two or more variables from `banner` whose levels will be crossed
#'   (interacted) to form additional crosstab columns. A crossed cell is a
#'   subgroup, so `min_eff_n` applies to it. Default `NULL`.
#' @param min_eff_n Numeric scalar, at or above `0`. `100` is the default.
#'   A subgroup whose effective sample size is below `min_eff_n` is not
#'   shown: its column is left out of every table. A subgroup is a banner
#'   level or a crossed cell of `interactions`. A subgroup whose effective
#'   sample size equals `min_eff_n` is shown. The test reads the effective
#'   sample size, not the unweighted count. `0` shows every subgroup.
#' @param variance One of `NULL`, `"se"`, or `"ci"`. What each estimate
#'   cell shows beside its percentage. `NULL` (default) shows nothing. `"se"`
#'   shows the standard error in parentheses, as in `(2.9%)`. `"ci"` shows
#'   the two bounds of the confidence interval in parentheses, with an
#'   en-dash between them. Each number is in percentage points
#'   at `decimals` places, with its own `%`. When `variance` is set, a legend
#'   row under each table title says what the parentheses hold.
#' @param variance_display One of `"cell"` (default) or `"row"`. Where the
#'   value of `variance` is written. `"cell"` writes it on a second line of
#'   the estimate cell, in a smaller grey font. `"row"` writes it on its own
#'   row directly under each estimate row, with the label columns blank. It
#'   has no effect when `variance` is `NULL`.
#' @param conf_level Numeric scalar in `(0, 1)`. Confidence level for
#'   intervals when `variance = "ci"`. Default `0.95`.
#' @param sample_size_display One of `"top"` (default), `"bottom"`, or
#'   `"none"`. Where each table writes its two sample-size rows,
#'   `Unweighted sample size` and `Effective sample size`. `"top"` writes
#'   them directly under the heading row. `"bottom"` writes them under the
#'   last estimate row. `"none"` writes neither row. Each row has one cell
#'   per column: the unweighted count, or the effective sample size at one
#'   decimal, of the subgroup or of the full sample. The counts do not depend
#'   on the tabulated variable, so a variable with missing answers shows
#'   response rows that total less than the count above them.
#' @param show_ess Logical, `TRUE` (default) or `FALSE`. Whether the
#'   `Effective sample size` row is written. `FALSE` keeps the
#'   `Unweighted sample size` row. It has no effect when
#'   `sample_size_display = "none"`.
#' @param decimals A whole number, 0 or more. Number of decimal places for
#'   displayed percentages. Default `1L`.
#' @param show_total Logical, `TRUE` (default) or `FALSE`. Whether each
#'   table writes the column of the whole sample before the banner columns.
#'   Its heading is `total_label`, and its spanner cell is empty. `FALSE`
#'   writes no such column, so each table has one column fewer.
#' @param total_label A single string, or `NULL` (default). The heading of
#'   the column that `show_total` writes. `NULL` reads `"Total"` when the
#'   design is restricted to a domain, because that column then holds the
#'   rows inside the domain, and `"Full Sample"` otherwise. A supplied string
#'   is used as given, on any design.
#' @param na.rm Logical, `TRUE` (default) or `FALSE`. Passed to
#'   [surveycore::get_freqs()] for every variable and every banner column.
#'   `TRUE` leaves missing values out. `FALSE` adds a response row for the
#'   respondents with a missing answer, and a column for the respondents with
#'   a missing value in a banner variable. Both read `na_label`. A missing
#'   value column is a subgroup like any other, so it is not shown when its
#'   effective sample size is below `min_eff_n`. A variable with no
#'   non-missing value is left out at either value.
#' @param na_label A single string. The text of the missing-value response
#'   row and of the missing-value banner column under `na.rm = FALSE`.
#'   Default `"No answer"`.
#' @param withheld_note One of `"once"` (default), `"every"`, or `"none"`.
#'   Where the list of withheld subgroups is written. `"once"` writes it on
#'   the `"About"` sheet. `"every"` writes it under each table. `"none"`
#'   writes it nowhere. The argument does not change which subgroups are
#'   withheld, and the console warning is raised at every value.
#' @param base_notes Optional named character vector mapping variable names
#'   to base descriptions (e.g.
#'   `c(q5 = "Base: adults who donated (n=425)")`). When a rendered table's
#'   first variable has an entry, its text is written as an italic row
#'   directly under the question title. For sata/battery groups the lookup
#'   key is the group's first member. Default `NULL`.
#'
#'   A variable with no entry falls back to its `universe` metadata, written
#'   as given, with no `Base:` prefix. A SATA or battery block takes the
#'   universe only when every member in the block carries the same text. A
#'   caller entry always wins over the universe, and the unanimity rule does
#'   not apply to it. With no entry and no universe, the block has no
#'   base-note row.
#'
#' @details
#' `export_crosstab()` runs two stages before it writes any block:
#'
#' - **The role guard** drops the columns of `vars` and `banner` whose `role`
#'   metadata marks them as not substantive.
#' - **The withholding step** computes the effective sample size of every
#'   banner level and every crossed cell of `interactions`. A subgroup below
#'   `min_eff_n` is withheld: it gets no column in any table, and one console
#'   warning lists every withheld subgroup. `withheld_note` sets where the
#'   workbook lists them.
#'
#' [surveycore::classify_question_type()] then reads the resolved `vars` and
#' returns the value that selects the render route. There are three routes:
#'
#' - **Single-response.** One block per variable, with one row per response
#'   value. The label column is `Response`.
#' - **SATA (select-all-that-apply).** One block per group, with one row per
#'   item, showing the percentage who chose it. The label column is `Item`.
#' - **Battery.** One block per group, with the rows of each item under the
#'   item's label. The block has two label columns, `Item` and `Response`, so
#'   it is one column wider than the others.
#'
#' A SATA or battery group renders once for the whole group, however many of
#' its members `vars` names. All three routes share the rows above and below
#' the data rows. See the Workbook Layout section.
#'
#' @section Workbook Layout:
#' **Sheets.** Sheet 1 is `"About"`. It holds up to three blocks:
#'
#' - **Survey metadata.** The dataset metadata set on the design, and a
#'   `Restricted to` row on a domain-restricted design.
#' - **Subgroups not shown.** The `min_eff_n` in force and one line per
#'   withheld subgroup, or `None`. Present when `withheld_note = "once"` and
#'   `min_eff_n > 0`.
#' - **What these numbers mean.** A glossary of the terms the workbook uses.
#'
#' The question sheets follow. `layout = "per_question"` writes one sheet per
#' block. `layout = "stacked"` writes every block on one `"Crosstab"` sheet.
#'
#' **Columns.** The label column or columns come first. Then the Total
#' column, when `show_total` is `TRUE`. Its heading is `total_label` and its
#' spanner cell is empty. Then one column group per banner variable, then one
#' per element of `interactions`. A spanner cell holds the banner variable's
#' label, and each heading below it names one level. A group whose every
#' level is withheld has no columns. The Total column stays when the full
#' sample is below `min_eff_n`.
#'
#' **Rows.** Each block writes these rows, in order:
#'
#' 1. The question text, or the group preface.
#' 2. The base note. Present when a note resolves.
#' 3. The variance legend. Present when `variance` is not `NULL`.
#' 4. The spanner row.
#' 5. The heading row.
#' 6. `Unweighted sample size` and `Effective sample size`, when
#'    `sample_size_display = "top"`. `show_ess = FALSE` leaves out the
#'    second.
#' 7. One row per response value, or per SATA item. Under
#'    `variance_display = "row"`, a variance row follows each one.
#' 8. The two sample-size rows, when `sample_size_display = "bottom"`.
#' 9. The withheld lines, when `withheld_note = "every"` and a subgroup is
#'    withheld.
#'
#' The block has no `100%` row and no per-response `N` column.
#'
#' @returns `invisible(file_name)`, the path supplied in `file_name`. The
#'   function is called for its side effect: it writes an `.xlsx` file.
#'   - The first sheet is `"About"`, with three blocks: the survey
#'     metadata, the subgroups not shown, and the glossary.
#'   - The question sheets follow, as `layout` arranges them.
#'   - Each percentage cell is a string, such as `"41.2%"`. It reads `-`
#'     when the cell has no estimate, `0%` for a true zero, and `<0.1%` or
#'     `>99.9%` (at `decimals = 1`) for a value that would round to 0 or 100.
#'   - Each table carries two italic sample-size rows, `Unweighted sample
#'     size` and `Effective sample size`, placed by `sample_size_display`.
#'   - The Total column takes the `total_label` heading and has an empty
#'     spanner cell.
#'   - No table has a per-response `N` column or a `100%` row.
#'
#' @examples
#' \dontrun{
#' df <- data.frame(
#'   q1    = sample(c("Agree", "Neutral", "Disagree"), 200, replace = TRUE),
#'   group = sample(c("A", "B"), 200, replace = TRUE),
#'   wt    = runif(200, 0.5, 1.5)
#' )
#' d <- surveycore::as_survey(df, weights = wt)
#' export_crosstab(d, vars = q1, banner = group, file_name = "crosstab.xlsx")
#' }
#'
#' @family frequency functions
#' @seealso [export_topline()] for topline (no banner) output,
#'   [surveycore::get_freqs()] for the underlying frequency function,
#'   [surveycore::classify_question_type()] for the classifier that selects
#'   the render route.
#' @export
export_crosstab <- function(
  design,
  vars,
  banner,
  file_name,
  layout = c("per_question", "stacked"),
  interactions = NULL,
  min_eff_n = 100,
  variance = NULL,
  variance_display = c("cell", "row"),
  conf_level = 0.95,
  sample_size_display = c("top", "bottom", "none"),
  show_ess = TRUE,
  decimals = 1L,
  show_total = TRUE,
  total_label = NULL,
  na.rm = TRUE,
  na_label = "No answer",
  withheld_note = c("once", "every", "none"),
  base_notes = NULL
) {
  # 1. survey_collection rejection FIRST
  if (S7::S7_inherits(design, surveycore::survey_collection)) {
    cli::cli_abort(
      c(
        "x" = "{.arg design} must be a single survey design, not a collection.",
        "i" = "Got class {.cls {class(design)}}.",
        "v" = "Use {.fn export_topline} for wave-comparison (trend) output."
      ),
      class = "surveyreports_error_collection_not_supported_for_crosstab"
    )
  }

  # Check surveycore is installed
  rlang::check_installed("surveycore")

  # 2. Inline design-type check
  if (!S7::S7_inherits(design, surveycore::survey_base)) {
    cli::cli_abort(
      c(
        "x" = "{.arg design} must be a survey design object.",
        "i" = "Got class {.cls {class(design)}}.",
        "v" = "Use {.fn surveycore::as_survey} to create a design object."
      ),
      class = "surveyreports_error_not_survey_object"
    )
  }

  # 3. NSE resolution for vars only
  vars_resolved <- names(tidyselect::eval_select(
    rlang::enquo(vars),
    design@data
  ))

  # 4. Shared input validation (errors 3-8)
  .validate_export_inputs(
    design,
    vars_resolved,
    file_name,
    conf_level,
    decimals
  )

  # 5. Banner NSE resolution (AFTER validate, so banner_not_found is error #9)
  banner_quo <- rlang::enquo(banner)
  banner_resolved <- tryCatch(
    names(tidyselect::eval_select(banner_quo, design@data)),
    error = function(e) {
      cli::cli_abort(
        c(
          "x" = "Banner variable not found in the design.",
          "i" = "The tidyselect expression for {.arg banner} failed: {conditionMessage(e)}",
          "v" = "Use bare column names that exist in the design."
        ),
        class = "surveyreports_error_banner_not_found"
      )
    }
  )

  # 6. Interactions validation
  if (!is.null(interactions)) {
    if (!is.list(interactions)) {
      cli::cli_abort(
        c(
          "x" = "{.arg interactions} must be a list or {.val NULL}.",
          "i" = "Got class {.cls {class(interactions)}}.",
          "v" = "Pass a list of character vectors, each naming 2+ variables from {.arg banner}."
        ),
        class = "surveyreports_error_interactions_not_list"
      )
    }
    .validate_interactions_in_banner(interactions, banner_resolved)
  }

  # 7. base_notes validation, on the caller's vector alone, then the merge
  # with the design's universe. surveycore metadata is not the caller's error
  # to fix, so it is never validated here (spec 3.6).
  .validate_base_notes(base_notes)
  resolved_notes <- .resolve_base_notes(design, base_notes)

  # 8. min_eff_n validation, before the role guard, so an invalid floor
  # aborts before any workbook is built (spec 3.11, spec 3.17).
  .validate_min_eff_n(min_eff_n)

  # 9. The design-variable check, on `vars` and then on `banner`, so a call
  # naming a design column in both reports `vars`. It runs before the role
  # guard, so a design column that also carries role = "weight" errors and
  # is not dropped with a warning (spec 3.11, spec 3.17).
  .reject_design_vars(design, vars_resolved, "vars")
  .reject_design_vars(design, banner_resolved, "banner")

  # 10. The role guard, on `vars` and then on `banner`. A dropped column never
  # reaches classification, so it forms no question group of its own
  # (spec 3.10).
  vars_resolved <- .apply_role_guard(
    design,
    vars_resolved,
    "vars",
    "surveyreports_error_vars_all_dropped"
  )
  banner_resolved <- .apply_role_guard(
    design,
    banner_resolved,
    "banner",
    "surveyreports_error_banner_empty_selection"
  )

  # 11. `interactions` again, against the surviving banner: an element that
  # names a dropped banner column passed step 7 and fails here (spec 3.10).
  .validate_interactions_in_banner(interactions, banner_resolved)

  # 12. The banner label checks, on the banner columns the role guard kept and
  # before any estimate runs (spec 3.7).
  .validate_banner_labels(design, banner_resolved, na.rm = na.rm)

  layout <- match.arg(layout)
  withheld_note <- match.arg(withheld_note)
  sample_size_display <- match.arg(sample_size_display)
  variance_display <- match.arg(variance_display)

  # The heading of the Total column. The NULL default reads "Total" on a
  # domain-restricted design, where the column holds in-domain estimates, and
  # "Full Sample" on every other design. A supplied label is used as given.
  # It is resolved here, before the counts frame is built, so the frame's
  # Total row never carries NULL (spec 3.9).
  if (is.null(total_label)) {
    total_label <- if (.has_domain(design)) "Total" else "Full Sample"
  }

  # The heading of each surviving banner column: its variable label, or its
  # name when no label is set (spec 3.8). A column that falls back is named
  # in the missing-label warning after estimation.
  heading_info <- lapply(banner_resolved, function(col) {
    .banner_heading(design, col)
  })
  banner_headings <- stats::setNames(
    vapply(heading_info, function(h) h$heading, character(1L)),
    banner_resolved
  )
  banner_fell_back <- banner_resolved[
    vapply(heading_info, function(h) h$fell_back, logical(1L))
  ]

  # 13. all_of() passes the resolved names as a selection, so tidyselect
  # raises no external-vector deprecation warning (spec 2.1).
  classify_out <- surveycore::classify_question_type(
    design,
    tidyselect::all_of(vars_resolved)
  )

  # 14. Estimation. The missing-label warning is raised here, after the frame
  # is built and before the all-NA drop: one warning for the `vars` columns,
  # read from the frame, and the banner columns together (spec 3.11,
  # spec 3.18).
  freq_result <- .build_freq_frame(
    design,
    vars_resolved,
    classify_out,
    banner_resolved = banner_resolved,
    interactions = interactions,
    variance = variance,
    conf_level = conf_level,
    min_eff_n = min_eff_n,
    emit_label_warning = FALSE,
    na.rm = na.rm,
    na_label = na_label
  )
  .warn_missing_label(
    .missing_label_vars(freq_result$frame),
    banner_fell_back
  )

  # 15. The all-NA drop. A variable with no non-missing value leaves `vars`
  # and `classify_out` before the workbook build, so no block, sheet or
  # cursor move is written for it (spec 3.11).
  kept <- .apply_all_na_drop(freq_result$frame, vars_resolved, classify_out)
  vars_resolved <- kept$vars
  classify_out <- kept$classify_out

  # 16. The withholding warnings, from the withheld frame that estimation
  # returned. They come after the all-NA drop, so a call whose every variable
  # is all-NA aborts at step 15 and raises none of them (spec 3.11).
  # The full-sample test reuses .build_withheld(), the one owner of the floor
  # comparison, on the full sample's own counts. It does not read the
  # subgroup frame, and it removes nothing (spec 3.5).
  full_counts <- .resolve_eff_n(design, na.rm = na.rm)
  full_sample <- .build_withheld(full_counts, min_eff_n, "")
  .emit_withholding_warnings(
    freq_result$withheld,
    freq_result$emptied_groups,
    full_sample,
    min_eff_n
  )

  # 17. The workbook build. The "About" cover sheet comes first. The caller
  # owns the withheld_note decision: the withheld frame reaches the cover
  # sheet only at "once", and NULL tells it to write no withheld block
  # (spec 3.14). min_eff_n and has_banner decide the glossary entry
  # `Why a column is missing`, and string_cells the `Percentages` entry,
  # because every estimate cell is a string (spec 3.15).
  wb <- .build_workbook(
    design,
    withheld = if (withheld_note == "once") freq_result$withheld else NULL,
    min_eff_n = min_eff_n,
    has_banner = TRUE,
    string_cells = TRUE,
    decimals = decimals,
    variance = variance
  )

  # The lines written at the end of each block, at "every" only (spec 3.16).
  withheld_lines <- if (withheld_note == "every") {
    .format_withheld_lines(freq_result$withheld, min_eff_n)
  } else {
    character(0)
  }

  # Every block takes the same arguments, so one call serves the three
  # routes. On the per-question layout each block gets its own sheet. Its
  # name goes through .unique_sheet_name() and is assigned back before the
  # sheet is added, so a variable named "About" cannot overwrite the cover
  # sheet (spec 3.14). On the stacked layout every block goes on one
  # "Crosstab" sheet, and the row cursor runs through them.
  # Every sheet hides its gridlines (spec 3.21.2).
  style <- .build_house_style()
  sheet_name <- "Crosstab"
  if (layout == "stacked") {
    wb <- wb$add_worksheet(sheet = sheet_name, grid_lines = FALSE)
  }
  current_row <- 1L
  groups_done <- character(0)

  # The width of every data column, in characters (spec 3.16). It comes from
  # the arguments alone, never from cell content: 12, or 15 + 2 * decimals
  # under variance = "ci", which holds the widest interval string at that
  # precision under both displays. Each sheet takes its widths once, after
  # its blocks are written: `sheet_cols` is the widest block on the sheet,
  # and `sheet_battery` says whether a battery block is on it.
  data_width <- if (identical(variance, "ci")) {
    style$widths$ci_base + style$widths$ci_step * decimals
  } else {
    style$widths$data
  }

  # The legend row of every block, or NULL under variance = NULL (spec 3.12).
  legend <- .build_variance_legend(variance, conf_level)
  sheet_cols <- 0L

  # A stacked sheet that holds a battery block freezes two label columns,
  # and its column B takes the battery's width (spec 3.16, spec 3.21.3).
  # The kept variables are known before the loop, so the widths a block's
  # row heights read are the widths the sheet gets.
  stacked_battery <- any(classify_out$type == "battery")
  sheet_battery <- layout == "stacked" && stacked_battery

  for (var in vars_resolved) {
    row_info <- classify_out[classify_out$variable == var, ]
    vtype <- row_info$type
    group_id <- row_info$group

    if (vtype != "single" && as.character(group_id) %in% groups_done) {
      next
    }

    block_vars <- var
    if (vtype != "single") {
      block_vars <- classify_out$variable[classify_out$group == group_id]
      groups_done <- c(groups_done, as.character(group_id))
    }
    var_frame <- freq_result$frame[
      freq_result$frame$variable %in% block_vars,
    ]

    # A battery block has two label columns, Item and Response.
    is_battery <- vtype == "battery"

    if (layout == "per_question") {
      sheet_name <- .unique_sheet_name(wb, block_vars[[1L]])
      wb <- wb$add_worksheet(sheet = sheet_name, grid_lines = FALSE)
      current_row <- 1L
      sheet_cols <- 0L
      sheet_battery <- is_battery
    }

    # The column groups of this block, and the counts frame of its
    # sample-size rows: one row per rendered data column, in write order
    # (spec 3.4).
    col_groups <- .build_col_groups(
      var_frame,
      banner_resolved,
      interactions,
      banner_headings,
      show_total,
      total_label
    )
    counts <- .block_counts(col_groups, freq_result$group_counts, full_counts)

    block_cols <- .count_render_cols(col_groups, if (is_battery) 2L else 1L)
    sheet_cols <- max(sheet_cols, block_cols)

    render <- switch(
      vtype,
      single = .render_crosstab_single,
      sata = .render_crosstab_sata,
      .render_crosstab_battery
    )
    result <- render(
      wb,
      sheet_name,
      var_frame,
      current_row,
      col_groups,
      counts,
      decimals,
      withheld_lines,
      resolved_notes,
      variance = variance,
      variance_display = variance_display,
      legend = legend,
      sample_size_display = sample_size_display,
      show_ess = show_ess,
      freeze_cols = if (sheet_battery) 2L else 1L,
      col_widths = .sheet_col_widths(
        block_cols,
        sheet_battery,
        layout,
        data_width,
        style
      ),
      style = style
    )

    wb <- result$wb
    current_row <- result$next_row + 1L

    if (layout == "per_question") {
      wb <- .write_sheet_columns(
        wb,
        sheet_name,
        sheet_cols,
        sheet_battery,
        layout,
        data_width,
        style
      )
    }
  }

  if (layout == "stacked") {
    wb <- .write_sheet_columns(
      wb,
      sheet_name,
      sheet_cols,
      sheet_battery,
      layout,
      data_width,
      style
    )
  }

  .save_workbook(wb, file_name)
  invisible(file_name)
}

# -- Withholding warnings ------------------------------------------------------

# The withholding warnings of step 16 of spec 3.11, in the order of that
# section. export_crosstab() calls it after the all-NA drop and before the
# workbook build.
# - surveyreports_warning_subgroup_withheld: once per call when the withheld
#   frame has rows. Its bullets are the lines of .format_withheld_lines(), so
#   the console, the About sheet and the block footer use one wording
#   (spec 3.14).
# - surveyreports_warning_banner_all_withheld: when `emptied_groups` names a
#   banner column or an interaction whose every level is withheld.
# - surveyreports_warning_full_sample_below_min: when `full_sample`, the
#   .build_withheld() frame of the full sample's own counts, has a row.
#   Nothing is removed for it (spec 3.5).
# Each bullet is interpolated from the vector and not parsed as cli markup, so
# a level label holding a brace prints as written.
#' @keywords internal
#' @noRd
.emit_withholding_warnings <- function(
  withheld,
  emptied_groups,
  full_sample,
  min_eff_n
) {
  lines <- .format_withheld_lines(withheld, min_eff_n)
  n_lines <- length(lines)
  if (n_lines > 0L) {
    bullets <- stats::setNames(
      paste0("{lines[[", seq_len(n_lines), "]]}"),
      rep("*", n_lines)
    )
    cli::cli_warn(
      c(
        "!" = paste0(
          "{n_lines} subgroup{?s} {?is/are} below {.arg min_eff_n} and ",
          "{?is/are} withheld."
        ),
        bullets,
        "i" = "Each withheld subgroup has no column in any table."
      ),
      class = "surveyreports_warning_subgroup_withheld"
    )
  }

  n_groups <- length(emptied_groups)
  if (n_groups > 0L) {
    cli::cli_warn(
      c(
        "!" = paste0(
          "Every subgroup of {n_groups} column group{?s} is below ",
          "{.arg min_eff_n}: {.field {emptied_groups}}."
        ),
        "i" = paste0(
          "{cli::qty(n_groups)}The tables are written without ",
          "{?that column group/those column groups}."
        )
      ),
      class = "surveyreports_warning_banner_all_withheld"
    )
  }

  if (nrow(full_sample) > 0L) {
    full_eff_n <- formatC(full_sample$n_eff[[1L]], format = "f", digits = 1L)
    floor_text <- format(min_eff_n, scientific = FALSE, trim = TRUE)
    cli::cli_warn(
      c(
        "!" = paste0(
          "The effective sample size of the full sample, {full_eff_n}, is ",
          "below {.arg min_eff_n} ({floor_text})."
        ),
        "i" = "The full sample is not a subgroup, so its column is still written."
      ),
      class = "surveyreports_warning_full_sample_below_min"
    )
  }
  invisible(TRUE)
}

# -- min_eff_n -----------------------------------------------------------------

# `min_eff_n` is one finite number at or above 0 (spec 3.17). export_crosstab()
# calls it at step 8 of spec 3.11, after the base_notes check and before the
# design-variable check. Each test closes one silent failure: a negative floor
# withholds nothing, NA makes every comparison NA, Inf withholds every
# subgroup, a length-2 vector recycles, and "100" compares as a string. The
# error is raised in the caller's frame, so its message names
# export_crosstab().
#' @keywords internal
#' @noRd
.validate_min_eff_n <- function(min_eff_n, call = rlang::caller_env()) {
  valid <- is.numeric(min_eff_n) &&
    length(min_eff_n) == 1L &&
    is.finite(min_eff_n) &&
    min_eff_n >= 0
  if (!valid) {
    cli::cli_abort(
      c(
        "x" = "{.arg min_eff_n} must be a single finite number at or above 0.",
        "i" = "Got {.val {min_eff_n}}.",
        "v" = "Use a single number at or above 0, such as the default 100."
      ),
      class = "surveyreports_error_invalid_min_eff_n",
      call = call
    )
  }
  invisible(TRUE)
}

# -- Interactions --------------------------------------------------------------

# Every variable of every `interactions` element must be in the banner.
#
# export_crosstab() calls it twice: at step 7 of spec 3.11, against the
# resolved banner, and at step 11, against the banner that survives the role
# guard (spec 3.10). A NULL `interactions` passes. The error is raised in the
# caller's frame, so its message names export_crosstab().
#' @keywords internal
#' @noRd
.validate_interactions_in_banner <- function(
  interactions,
  banner_resolved,
  call = rlang::caller_env()
) {
  for (elem in interactions) {
    not_in_banner <- elem[!elem %in% banner_resolved]
    if (length(not_in_banner) > 0L) {
      n_not_in <- length(not_in_banner)
      cli::cli_abort(
        c(
          "x" = paste0(
            "{cli::qty(n_not_in)}Interaction variable{?s} ",
            "{.field {not_in_banner}} not found in {.arg banner}."
          ),
          "i" = paste0(
            "All variables in each interactions element must also appear ",
            "in {.arg banner}."
          ),
          "v" = paste0(
            "{cli::qty(n_not_in)}Add the missing variable{?s} to ",
            "{.arg banner}, or remove them from {.arg interactions}."
          )
        ),
        class = "surveyreports_error_interaction_not_in_banner",
        call = call
      )
    }
  }
  invisible(TRUE)
}

# -- Banner labels -------------------------------------------------------------

# The banner label checks of spec 3.7. export_crosstab() calls it at step 12
# of spec 3.11, on the banner columns that survive the role guard, so no
# check runs on a column that is about to be dropped. Two conditions abort:
# - one value label on 2 or more codes. get_freqs() would otherwise abort
#   with the base R message "factor level is duplicated".
# - 2 or more observed codes with no value label. Each one keys as a missing
#   value, so two subgroups would share one heading.
# A column with no value labels passes, and so does a column with exactly
# one unlabelled observed code: that code is a real subgroup whose level is
# NA. An unlabelled code held by no row does not count. "Observed" reads
# every row of @data. Under na.rm = FALSE a third condition aborts: one
# unlabelled observed code and missing values in scope, which would share
# one NA-keyed column. The error is raised in the caller's frame, so its
# message names export_crosstab().
#' @keywords internal
#' @noRd
.validate_banner_labels <- function(
  design,
  cols,
  na.rm = TRUE,
  call = rlang::caller_env()
) {
  for (col in cols) {
    labels <- surveycore::extract_val_labels(
      design,
      tidyselect::all_of(col)
    )[[col]]
    if (is.null(labels)) {
      next
    }

    repeated <- unique(names(labels)[duplicated(names(labels))])
    if (length(repeated) > 0L) {
      cli::cli_abort(
        c(
          "x" = paste0(
            "Banner column {.field {col}} uses one value label for 2 or ",
            "more codes."
          ),
          "i" = "Repeated label{?s}: {.val {repeated}}.",
          "v" = paste0(
            "Use {.fn surveycore::set_val_labels} to give each code its ",
            "own label."
          )
        ),
        class = "surveyreports_error_duplicate_value_label",
        call = call
      )
    }

    observed <- unique(stats::na.omit(as.vector(design@data[[col]])))
    unlabelled <- sort(setdiff(observed, unname(labels)))
    if (length(unlabelled) >= 2L) {
      cli::cli_abort(
        c(
          "x" = paste0(
            "Banner column {.field {col}} has {length(unlabelled)} observed ",
            "codes with no value label."
          ),
          "i" = "Codes with no label: {.val {unlabelled}}.",
          "v" = paste0(
            "Use {.fn surveycore::set_val_labels} to label these codes, so ",
            "at most one is left without a label."
          )
        ),
        class = "surveyreports_error_multiple_unlabelled_codes",
        call = call
      )
    }

    # Under na.rm = FALSE the missing values form a level of their own, and
    # it keys as NA, as the one unlabelled code does. So the two would share
    # one column: count the missing level as a second unlabelled code
    # (spec 3.7, decision 2026-11-30). The missing values are counted in
    # scope, from get_effective_n(), so a domain or a twophase subset that
    # holds none of them does not abort.
    if (!na.rm && length(unlabelled) == 1L) {
      in_scope <- .resolve_eff_n(design, group_var = col, na.rm = FALSE)
      if (sum(is.na(in_scope$level)) >= 2L) {
        cli::cli_abort(
          c(
            "x" = paste0(
              "Banner column {.field {col}} has an observed code with no ",
              "value label and missing values."
            ),
            "i" = paste0(
              "Under {.code na.rm = FALSE} the unlabelled code ",
              "{.val {unlabelled}} and the missing values would share one ",
              "column."
            ),
            "v" = paste0(
              "Use {.fn surveycore::set_val_labels} to label the code, or ",
              "use {.code na.rm = TRUE}."
            )
          ),
          class = "surveyreports_error_multiple_unlabelled_codes",
          call = call
        )
      }
    }
  }
  invisible(TRUE)
}

# -- Sheet names -------------------------------------------------------------------

# A sheet name that does not collide with one already in `wb` (spec 2.2,
# spec 3.14). The comparison folds case, because Excel and openxlsx2 treat
# sheet names case-insensitively. The name is truncated to 31 characters
# first; when it is taken, the suffix _2, _3, ... is added until it is free.
# The spec says "truncate, then suffix" but does not say how long the result
# may be. This reads it as: the result is never longer than 31 characters,
# because Excel and openxlsx2 reject a longer name, and the spec names two
# variables whose names share their first 31 characters as a case this helper
# closes. So a suffixed name shortens its base until base + suffix fits.
#' @keywords internal
#' @noRd
.unique_sheet_name <- function(wb, name) {
  max_chars <- 31L
  taken <- tolower(openxlsx2::wb_get_sheet_names(wb))
  candidate <- substr(name, 1L, max_chars)
  k <- 1L
  while (tolower(candidate) %in% taken) {
    k <- k + 1L
    suffix <- paste0("_", k)
    candidate <- paste0(
      substr(name, 1L, max_chars - nchar(suffix)),
      suffix
    )
  }
  candidate
}

# -- Shared column-group helpers --------------------------------------------------

# The column groups of one block. A group's `subgroup_var` is the key into
# the frame, built from column names. Its `spanner` is the display text, built
# from banner_headings, a character vector of headings named by banner column
# (spec 3.8): `Gender`, and `Gender x Region` for an interaction. When
# `show_total` is TRUE, the Total group comes first. Its heading is the
# resolved `total_label` and its spanner is empty (spec 3.9). When
# `show_total` is FALSE, no Total group is built at all.
#' @keywords internal
#' @noRd
.build_col_groups <- function(
  frame,
  banner_resolved,
  interactions,
  banner_headings,
  show_total = TRUE,
  total_label = "Full Sample"
) {
  col_groups <- list()

  for (bv in banner_resolved) {
    bv_rows <- frame[
      frame$subgroup_type == "banner" & frame$subgroup_var == bv,
    ]
    levels_present <- unique(bv_rows$subgroup_value)
    if (length(levels_present) == 0L) {
      next
    }
    col_groups[[length(col_groups) + 1L]] <- list(
      spanner = banner_headings[[bv]],
      levels = levels_present,
      type = "banner",
      subgroup_var = bv
    )
  }

  if (!is.null(interactions)) {
    for (int_vars in interactions) {
      int_label <- .interaction_label(int_vars)
      int_rows <- frame[
        frame$subgroup_type == "interaction" &
          frame$subgroup_var == int_label,
      ]
      levels_present <- unique(int_rows$subgroup_value)
      if (length(levels_present) == 0L) {
        next
      } # nocov
      col_groups[[length(col_groups) + 1L]] <- list(
        spanner = paste(
          unname(banner_headings[int_vars]),
          collapse = " \u00d7 "
        ),
        levels = levels_present,
        type = "interaction",
        subgroup_var = int_label
      )
    }
  }

  if (show_total) {
    col_groups <- c(
      list(.total_col_group(total_label, spanner = "")),
      col_groups
    )
  }
  col_groups
}

# The width of one block: its label columns plus one column per level.
#' @keywords internal
#' @noRd
.count_render_cols <- function(col_groups, n_labels = 1L) {
  n_labels +
    sum(vapply(col_groups, function(cg) length(cg$levels), integer(1L)))
}

#' @keywords internal
#' @noRd
.write_question_title <- function(wb, sheet, question_text, start_row, n_cols) {
  wb <- wb$add_data(
    sheet = sheet,
    x = question_text,
    start_row = start_row,
    start_col = 1L
  )
  if (n_cols > 1L) {
    wb <- wb$merge_cells(
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = start_row, cols = 1L:n_cols)
    )
  }
  wb
}

# The spanner row and the heading row of one block. `label_cols` is the
# character vector of label-column headings: "Response", "Item", or "Item"
# then "Response" for a battery. The headings go in columns 1 to
# length(label_cols), and the banner spanners start in the next column
# (spec 2.3).
#' @keywords internal
#' @noRd
.write_crosstab_headers <- function(
  wb,
  sheet,
  spanner_row,
  header_row,
  col_groups,
  label_cols
) {
  # The heading row is one run of cells: the label headings, then every
  # level of every column group.
  headings <- c(label_cols, unlist(lapply(col_groups, function(cg) cg$levels)))
  wb <- .write_cells(wb, sheet, matrix(headings, nrow = 1L), header_row)

  current_col <- length(label_cols) + 1L
  for (cg in col_groups) {
    span_start <- current_col
    span_end <- span_start + length(cg$levels) - 1L

    wb <- wb$add_data(
      sheet = sheet,
      x = cg$spanner,
      start_row = spanner_row,
      start_col = span_start
    )
    if (span_end > span_start) {
      wb <- wb$merge_cells(
        sheet = sheet,
        dims = openxlsx2::wb_dims(
          rows = spanner_row,
          cols = span_start:span_end
        )
      )
    }
    current_col <- span_end + 1L
  }

  wb
}

# -- Sample-size counts ------------------------------------------------------------

# The counts frame of one block (spec 3.4): level, n and n_eff, one row per
# rendered data column, in the order of `col_groups`. The Total column is a
# row whose level is its heading, with the full sample's counts. Every other
# level takes its row from the .resolve_eff_n() frame of its column group,
# keyed by the group's subgroup_var. Withheld levels are absent from
# `col_groups`, so they are absent here. A block with no column group gives a
# zero-row frame.
#' @keywords internal
#' @noRd
.block_counts <- function(col_groups, group_counts, full_counts) {
  rows <- lapply(col_groups, function(cg) {
    if (identical(cg$type, "total_col")) {
      return(tibble::tibble(
        level = cg$levels,
        n = full_counts$n[[1L]],
        n_eff = full_counts$n_eff[[1L]]
      ))
    }
    tbl <- group_counts[[cg$subgroup_var]]
    idx <- match(cg$levels, tbl$level)
    tibble::tibble(level = cg$levels, n = tbl$n[idx], n_eff = tbl$n_eff[idx])
  })
  dplyr::bind_rows(
    tibble::tibble(level = character(0), n = integer(0), n_eff = double(0)),
    rows
  )
}

# -- Sheet columns -----------------------------------------------------------------

# The fixed widths of the first `n_cols` columns of one question sheet
# (spec 3.16), in characters, from the house style.
# - Column A, the label column, is 44 characters.
# - Each data column is `data_width` characters.
# - On a sheet that holds a battery block, column B is its Response label
#   column. On the per-question layout it is a label column only, so it is
#   20. On the stacked layout it is also a data column of every other block,
#   so it takes the larger of 20 and `data_width`.
# The widths are never auto-fit, so a label change moves no width. The same
# vector gives each block the widths its row heights read (spec 3.21.6).
#' @keywords internal
#' @noRd
.sheet_col_widths <- function(n_cols, has_battery, layout, data_width, style) {
  widths <- rep(data_width, n_cols)
  widths[[1L]] <- style$widths$label
  if (has_battery && n_cols >= 2L) {
    battery <- style$widths$battery_response
    widths[[2L]] <- if (layout == "stacked") {
      max(battery, data_width)
    } else {
      battery
    }
  }
  widths
}

# Sets the column widths of one question sheet. export_crosstab() calls it
# once per sheet, after the sheet's blocks are written. `n_cols` is the
# widest block on the sheet.
#' @keywords internal
#' @noRd
.write_sheet_columns <- function(
  wb,
  sheet,
  n_cols,
  has_battery,
  layout,
  data_width,
  style
) {
  wb$set_col_widths(
    sheet = sheet,
    cols = seq_len(n_cols),
    widths = .sheet_col_widths(n_cols, has_battery, layout, data_width, style)
  )
}

# -- Block preamble and footer -----------------------------------------------------

# The opening sequence of one block, rows 1 to 7 of spec 3.16: the title, the
# base note when one resolves, the variance legend when `variance` is set,
# the spanner row, the heading row, and the two sample-size rows when
# sample_size_display is "top". `base_note` and `legend` are character(1) or
# NULL, and NULL writes no row. `label_cols` is the vector of label-column
# headings; its length is the number of label columns. The title, the base
# note and the legend are merged across the label and data columns. Returns
# list(wb = , next_row = , layout = ), where next_row is the first data row
# and layout is the record of the rows it wrote, for .write_block_style()
# (spec 3.21.7). It also sets the sheet's freeze pane, which freezes the
# first `freeze_cols` columns: 1, or 2 on a sheet with a battery block
# (spec 3.21.3).
#' @keywords internal
#' @noRd
.render_block_preamble <- function(
  wb,
  sheet,
  start_row,
  question_text,
  base_note,
  legend,
  col_groups,
  label_cols,
  counts,
  sample_size_display,
  show_ess,
  freeze_cols = 1L
) {
  n_cols <- .count_render_cols(col_groups, length(label_cols))
  wb <- .write_question_title(wb, sheet, question_text, start_row, n_cols)
  row <- start_row + 1L

  # The base note and the legend share one row shape: merged across the
  # block (spec 3.16, rows 2 and 3).
  notes <- Filter(Negate(is.null), list(base_note, legend))
  note_rows <- row + seq_along(notes) - 1L
  for (k in seq_along(notes)) {
    wb <- .write_base_note(wb, sheet, notes[[k]], note_rows[[k]], n_cols)
  }
  row <- row + length(notes)

  spanner_row <- row
  heading_row <- row + 1L
  wb <- .write_crosstab_headers(
    wb,
    sheet,
    spanner_row,
    heading_row,
    col_groups,
    label_cols
  )
  row <- row + 2L

  ss_rows <- integer(0)
  if (sample_size_display == "top") {
    res <- .write_sample_size_rows(
      wb,
      sheet,
      row,
      length(label_cols),
      counts,
      show_ess
    )
    wb <- res$wb
    ss_rows <- seq.int(row, res$next_row - 1L)
    row <- res$next_row
  }

  # The freeze pane splits at the first data row, so the title, the headings
  # and the counts stay in view (spec 3.16), and right of the label columns
  # (spec 3.21.3). Under "bottom" the counts are below the data, and no pane
  # is written. A sheet takes one pane, from its first block: that block
  # starts at row 1 on every sheet, so a later block on the stacked sheet
  # sets none.
  if (start_row == 1L && sample_size_display != "bottom") {
    wb <- wb$freeze_pane(
      sheet = sheet,
      first_active_row = row,
      first_active_col = freeze_cols + 1L
    )
  }

  # The column groups by their first and last block column. The Total
  # group's spanner is empty, so it is not labelled.
  groups <- list()
  col <- length(label_cols) + 1L
  for (cg in col_groups) {
    width <- length(cg$levels)
    if (width > 0L) {
      groups[[length(groups) + 1L]] <- list(
        first = col,
        last = col + width - 1L,
        label = if (is.na(cg$spanner)) "" else cg$spanner
      )
    }
    col <- col + width
  }

  layout <- list(
    kind = "crosstab",
    n_cols = n_cols,
    label_cols = length(label_cols),
    title = start_row,
    title_text = question_text,
    note = note_rows,
    note_text = vapply(notes, as.character, character(1L)),
    spanner = spanner_row,
    groups = groups,
    heading = heading_row,
    sample_size = ss_rows,
    sample_size_display = sample_size_display
  )
  list(wb = wb, next_row = row, layout = layout)
}

# The closing sequence of one block (spec 3.16): the two sample-size rows when
# sample_size_display is "bottom", then the withheld lines, one per row in
# column A, each merged across the block (spec 3.21.3). The caller passes
# character(0) as `withheld_lines` unless withheld_note is "every", and then
# no line is written. Returns list(wb = , next_row = , layout = ), where
# layout holds the rows it wrote, for .write_block_style().
#' @keywords internal
#' @noRd
.render_block_footer <- function(
  wb,
  sheet,
  start_row,
  label_cols,
  counts,
  sample_size_display,
  show_ess,
  withheld_lines,
  n_cols = length(label_cols) + nrow(counts)
) {
  row <- start_row
  ss_rows <- integer(0)
  if (sample_size_display == "bottom") {
    res <- .write_sample_size_rows(
      wb,
      sheet,
      row,
      length(label_cols),
      counts,
      show_ess
    )
    wb <- res$wb
    ss_rows <- seq.int(row, res$next_row - 1L)
    row <- res$next_row
  }

  withheld_rows <- row + seq_along(withheld_lines) - 1L
  for (k in seq_along(withheld_lines)) {
    wb <- wb$add_data(
      sheet = sheet,
      x = withheld_lines[[k]],
      start_row = withheld_rows[[k]],
      start_col = 1L
    )
    if (n_cols > 1L) {
      wb <- wb$merge_cells(
        sheet = sheet,
        dims = openxlsx2::wb_dims(rows = withheld_rows[[k]], cols = 1:n_cols)
      )
    }
  }
  row <- row + length(withheld_lines)

  layout <- list(
    withheld = withheld_rows,
    withheld_text = as.character(withheld_lines)
  )
  if (length(ss_rows) > 0L) {
    layout$sample_size <- ss_rows
  }
  list(wb = wb, next_row = row, layout = layout)
}

# Joins the layout records of a block's preamble, data rows and footer, and
# styles the block once (spec 3.21.7). `body` holds the route's own rows:
# response, stripe, variance, item_label and interval. Returns wb.
#' @keywords internal
#' @noRd
.style_crosstab_block <- function(wb, sheet, pre, body, foot, widths, style) {
  layout <- utils::modifyList(pre$layout, body)
  layout <- utils::modifyList(layout, foot$layout)
  layout$widths <- widths[seq_len(layout$n_cols)]
  .write_block_style(wb, sheet, layout, style)
}

# -- Render helpers ---------------------------------------------------------------

# The three routes share one signature. Each writes its preamble, its data
# rows, then its footer, and then styles the block once (spec 3.21.7).
# `variance`, `variance_display` and `legend` come from export_crosstab():
# the legend goes to the preamble, and the other two decide the variance
# string of each cell and where it is written (spec 3.12). `freeze_cols` goes
# to the preamble. `col_widths` are the widths of the block's columns on its
# sheet, which the row heights read, and `style` is .build_house_style().
# `...` carries the two sample-size arguments from export_crosstab() to
# .render_block_preamble() and .render_block_footer() unread, so the branch on
# them lives in those two helpers alone (spec 3.16).
#' @keywords internal
#' @noRd
.render_crosstab_single <- function(
  wb,
  sheet,
  frame,
  start_row,
  col_groups,
  counts,
  decimals,
  withheld_lines,
  base_notes = NULL,
  variance = NULL,
  variance_display = "cell",
  legend = NULL,
  ...,
  freeze_cols = 1L,
  col_widths = NULL,
  style = .build_house_style()
) {
  label_cols <- "Response"
  pre <- .render_block_preamble(
    wb,
    sheet,
    start_row,
    frame$question_text[[1L]],
    .base_note_for(frame, base_notes),
    legend,
    col_groups,
    label_cols,
    counts,
    ...,
    freeze_cols = freeze_cols
  )
  wb <- pre$wb

  # Value order from the total rows
  total_rows <- frame[frame$subgroup_type == "total", ]
  values <- unique(total_rows$value)

  # Data rows: one per response value, each followed by its variance row
  # under variance_display = "row".
  step <- .rows_per_estimate(variance, variance_display)
  data_start <- pre$next_row
  est_rows <- data_start + (seq_along(values) - 1L) * step
  cells <- list()
  for (j in seq_along(values)) {
    val <- values[[j]]
    row_num <- est_rows[[j]]

    # Row label
    cells[[length(cells) + 1L]] <- list(row = row_num, col = 1L, text = val)

    current_col <- 2L
    for (cg in col_groups) {
      for (level in cg$levels) {
        col_rows <- .cell_rows(frame, cg, level)
        own <- .cell_rows(frame, cg, level, val = val)
        cells[[length(cells) + 1L]] <- list(
          row = row_num,
          col = current_col,
          text = .fmt_pct_cell(col_rows, own, decimals),
          variance = .fmt_variance(
            own,
            variance,
            decimals,
            .col_has_rows(col_rows)
          )
        )
        current_col <- current_col + 1L
      }
    }
  }
  wb <- .write_block_cells(wb, sheet, cells, variance_display, style)

  foot <- .render_block_footer(
    wb,
    sheet,
    data_start + length(values) * step,
    label_cols,
    counts,
    withheld_lines = withheld_lines,
    ...
  )
  # Each response row is its own stripe (spec 3.21.3).
  body <- .estimate_rows_layout(
    est_rows,
    seq_along(est_rows),
    variance,
    variance_display
  )
  wb <- .style_crosstab_block(
    foot$wb,
    sheet,
    pre,
    body,
    foot,
    col_widths,
    style
  )
  list(wb = wb, next_row = foot$next_row)
}

#' @keywords internal
#' @noRd
.render_crosstab_sata <- function(
  wb,
  sheet,
  frame,
  start_row,
  col_groups,
  counts,
  decimals,
  withheld_lines,
  base_notes = NULL,
  variance = NULL,
  variance_display = "cell",
  legend = NULL,
  ...,
  freeze_cols = 1L,
  col_widths = NULL,
  style = .build_house_style()
) {
  label_cols <- "Item"
  sata_vars <- unique(frame$variable)
  pre <- .render_block_preamble(
    wb,
    sheet,
    start_row,
    .group_header_text(frame),
    .base_note_for(frame, base_notes),
    legend,
    col_groups,
    label_cols,
    counts,
    ...,
    freeze_cols = freeze_cols
  )
  wb <- pre$wb

  # Data rows: one row per SATA item, each followed by its variance row under
  # variance_display = "row". The cell is the share of the item's chosen
  # value, the row the frame marks in sata_chosen (code 1; see
  # .extract_sata_chosen()). The item's whole column decides 0% against `-`
  # (spec 3.3).
  step <- .rows_per_estimate(variance, variance_display)
  data_start <- pre$next_row
  est_rows <- data_start + (seq_along(sata_vars) - 1L) * step
  cells <- list()
  for (j in seq_along(sata_vars)) {
    var <- sata_vars[[j]]
    row_num <- est_rows[[j]]

    item_label <- frame$var_label[frame$variable == var][[1L]]

    cells[[length(cells) + 1L]] <- list(
      row = row_num,
      col = 1L,
      text = item_label
    )

    current_col <- 2L
    for (cg in col_groups) {
      for (level in cg$levels) {
        col_rows <- .cell_rows(frame, cg, level, var = var)
        own <- col_rows[which(col_rows$sata_chosen), , drop = FALSE]
        cells[[length(cells) + 1L]] <- list(
          row = row_num,
          col = current_col,
          text = .fmt_pct_cell(col_rows, own, decimals),
          variance = .fmt_variance(
            own,
            variance,
            decimals,
            .col_has_rows(col_rows)
          )
        )
        current_col <- current_col + 1L
      }
    }
  }
  wb <- .write_block_cells(wb, sheet, cells, variance_display, style)

  foot <- .render_block_footer(
    wb,
    sheet,
    data_start + length(sata_vars) * step,
    label_cols,
    counts,
    withheld_lines = withheld_lines,
    ...
  )
  # Each item row is its own stripe (spec 3.21.3).
  body <- .estimate_rows_layout(
    est_rows,
    seq_along(est_rows),
    variance,
    variance_display
  )
  wb <- .style_crosstab_block(
    foot$wb,
    sheet,
    pre,
    body,
    foot,
    col_widths,
    style
  )
  list(wb = wb, next_row = foot$next_row)
}

#' @keywords internal
#' @noRd
.render_crosstab_battery <- function(
  wb,
  sheet,
  frame,
  start_row,
  col_groups,
  counts,
  decimals,
  withheld_lines,
  base_notes = NULL,
  variance = NULL,
  variance_display = "cell",
  legend = NULL,
  ...,
  freeze_cols = 2L,
  col_widths = NULL,
  style = .build_house_style()
) {
  # Item and Response label columns, so the data columns start at column 3.
  label_cols <- c("Item", "Response")
  bat_vars <- unique(frame$variable)
  pre <- .render_block_preamble(
    wb,
    sheet,
    start_row,
    .group_header_text(frame),
    .base_note_for(frame, base_notes),
    legend,
    col_groups,
    label_cols,
    counts,
    ...,
    freeze_cols = freeze_cols
  )
  wb <- pre$wb

  # Data rows: one row per battery sub-item x scale value, each followed by
  # its variance row under variance_display = "row". A battery block stripes
  # by item, so every row of one item takes that item's stripe number
  # (spec 3.21.3).
  step <- .rows_per_estimate(variance, variance_display)
  est_rows <- integer(0)
  stripes <- integer(0)
  item_rows <- integer(0)
  current_row <- pre$next_row
  cells <- list()
  for (k in seq_along(bat_vars)) {
    var <- bat_vars[[k]]
    var_frame <- frame[frame$variable == var, ]
    item_label <- var_frame$var_label[[1L]]

    # Scale values from total rows for this sub-item
    total_sub <- var_frame[var_frame$subgroup_type == "total", ]
    values <- unique(total_sub$value)

    # Item label once, on its first value row
    cells[[length(cells) + 1L]] <- list(
      row = current_row,
      col = 1L,
      text = item_label
    )
    item_rows <- c(item_rows, current_row)

    for (val in values) {
      cells[[length(cells) + 1L]] <- list(
        row = current_row,
        col = 2L,
        text = val
      )

      current_col <- 3L
      for (cg in col_groups) {
        for (level in cg$levels) {
          col_rows <- .cell_rows(frame, cg, level, var = var)
          own <- .cell_rows(frame, cg, level, val = val, var = var)
          cells[[length(cells) + 1L]] <- list(
            row = current_row,
            col = current_col,
            text = .fmt_pct_cell(col_rows, own, decimals),
            variance = .fmt_variance(
              own,
              variance,
              decimals,
              .col_has_rows(col_rows)
            )
          )
          current_col <- current_col + 1L
        }
      }

      est_rows <- c(est_rows, current_row)
      stripes <- c(stripes, k)
      current_row <- current_row + step
    }
  }
  wb <- .write_block_cells(wb, sheet, cells, variance_display, style)

  foot <- .render_block_footer(
    wb,
    sheet,
    current_row,
    label_cols,
    counts,
    withheld_lines = withheld_lines,
    ...
  )
  body <- .estimate_rows_layout(est_rows, stripes, variance, variance_display)
  body$item_label <- item_rows
  wb <- .style_crosstab_block(
    foot$wb,
    sheet,
    pre,
    body,
    foot,
    col_widths,
    style
  )
  list(wb = wb, next_row = foot$next_row)
}

# The data-row part of a block's layout record (spec 3.21.7): the estimate
# rows and the stripe number of each, the variance row under each estimate
# row under variance_display = "row", and whether the interval shares the
# estimate cell, which fixes the estimate rows at 30 points (spec 3.21.6).
#' @keywords internal
#' @noRd
.estimate_rows_layout <- function(rows, stripes, variance, variance_display) {
  has_variance <- !is.null(variance)
  list(
    response = rows,
    stripe = stripes,
    variance = if (has_variance && variance_display == "row") {
      rows + 1L
    } else {
      integer(0)
    },
    item_label = integer(0),
    interval = has_variance && variance_display == "cell"
  )
}

# One estimate cell of a render route, as a string (spec 3.3). `col_rows` are
# the frame rows of the cell's variable in the cell's banner column: every
# value, chosen or not. `own` is the cell's own row: the response value, or
# the chosen row of a SATA item. It may have no rows.
#
# The whole column decides between `0%` and `-` (gap 17). The column has
# rows when any of `col_rows` has n > 0. get_freqs() emits placeholder rows
# with n = 0, so row presence alone is not the test. When the column has rows
# and `own` is absent or has n = 0, nobody there chose the value, and the
# estimate is 0. `pct` reaches .fmt_pct() as the proportion surveycore
# returns; .fmt_pct() does the conversion to percentage points.
#' @keywords internal
#' @noRd
.fmt_pct_cell <- function(col_rows, own, decimals) {
  own_n <- if (nrow(own) > 0L) own$n[[1L]] else 0L
  p <- if (isTRUE(own_n > 0L)) own$pct[[1L]] else 0
  .fmt_pct(p, decimals, .col_has_rows(col_rows))
}

# TRUE when any frame row of the cell's banner column has n > 0 (spec 3.3,
# gap 17). .fmt_pct_cell() reads it for the estimate, and each render route
# passes it to the variance formatter, so a `-` cell carries no variance.
#' @keywords internal
#' @noRd
.col_has_rows <- function(col_rows) {
  any(col_rows$n > 0L, na.rm = TRUE)
}

# The number of sheet rows one estimate takes: 2 when the variance has its
# own row under the estimate row, else 1 (spec 3.12, spec 3.16).
# variance_display is inert when variance is NULL.
#' @keywords internal
#' @noRd
.rows_per_estimate <- function(variance, variance_display) {
  if (!is.null(variance) && variance_display == "row") 2L else 1L
}

# Writes the label and estimate cells of one block's data rows (spec 3.12).
# `cells` is a list with one element per cell: list(row = , col = , text = ,
# variance = ). A label cell has no `variance`. The plain cells go to
# .write_cells() together, so the block takes a few wb$add_data() calls, not
# one per cell.
# - An empty `variance` writes the estimate alone, as plain text. That is
#   every cell under variance = NULL, a `-` cell, and a 0% cell with no row of
#   its own. Under "row" its variance-row cell stays blank.
# - Under "cell" the cell holds rich text in two runs (spec 3.21.3): the
#   estimate in the estimate font, then a line break and the variance string
#   in the interval font. Both fonts come from `style`, .build_house_style().
#   A rich cell takes its own call.
# - Under "row" the estimate goes in `row` and the variance string in the
#   same column of the row below.
# The cell style, the wrap and the row height are set by .write_block_style().
#' @keywords internal
#' @noRd
.write_block_cells <- function(
  wb,
  sheet,
  cells,
  variance_display,
  style = .build_house_style()
) {
  row <- vapply(cells, function(cl) as.integer(cl$row), integer(1L))
  col <- vapply(cells, function(cl) as.integer(cl$col), integer(1L))
  text <- vapply(cells, function(cl) as.character(cl$text), character(1L))
  variance <- vapply(
    cells,
    function(cl) if (is.null(cl$variance)) "" else cl$variance,
    character(1L)
  )
  is_rich <- nzchar(variance) & variance_display == "cell"
  is_below <- nzchar(variance) & variance_display == "row"

  # The plain cells: every cell but a rich one, and the variance strings
  # under "row" one row below their estimate.
  plain_row <- c(row[!is_rich], row[is_below] + 1L)
  plain_col <- c(col[!is_rich], col[is_below])
  plain_text <- c(text[!is_rich], variance[is_below])
  if (length(plain_row) > 0L) {
    first_row <- min(plain_row)
    idx <- cbind(plain_row - first_row + 1L, plain_col)
    n_rows <- max(idx[, 1L])
    grid <- matrix(NA_character_, n_rows, max(plain_col))
    keep <- matrix(FALSE, n_rows, max(plain_col))
    grid[idx] <- plain_text
    keep[idx] <- TRUE
    wb <- .write_cells(wb, sheet, grid, first_row, 1L, keep)
  }

  run <- function(text, el) {
    openxlsx2::fmt_txt(
      text,
      font = style$font,
      size = el$size,
      color = openxlsx2::wb_color(hex = el$colour)
    )
  }
  for (k in which(is_rich)) {
    rich <- run(text[[k]], style$elements$estimate) +
      run(paste0("\n", variance[[k]]), style$elements$interval)
    wb <- wb$add_data(
      sheet = sheet,
      x = rich,
      start_row = row[[k]],
      start_col = col[[k]]
    )
  }
  wb
}

# The legend row of every block (spec 3.12), or NULL under variance = NULL.
# The level is formatted by .fmt_pct(), which owns the conversion from a
# proportion to percentage points (spec 3.3), at up to 4 decimal places, so
# 0.95 reads 95% and 0.975 reads 97.5%.
#' @keywords internal
#' @noRd
.build_variance_legend <- function(variance, conf_level) {
  if (is.null(variance)) {
    return(NULL)
  }
  if (identical(variance, "se")) {
    return("Percentages; standard error in parentheses.")
  }
  paste0(
    "Percentages; ",
    .fmt_pct(conf_level, 4L, TRUE),
    " confidence interval in parentheses."
  )
}
