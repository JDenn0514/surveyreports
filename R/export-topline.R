#' Export a topline frequency table to an Excel workbook
#'
#' Produces a publication-quality topline frequency table for one or more
#' survey variables, written to a styled `.xlsx` workbook. Each variable is
#' auto-classified (single-choice, SATA, or battery) via
#' [surveycore::classify_question_type()] and rendered to its appropriate
#' table block on a single sheet named `"Topline"`.
#'
#' @param design A survey design object created by
#'   [surveycore::as_survey()], [surveycore::as_survey_replicate()],
#'   [surveycore::as_survey_twophase()], or
#'   [surveycore::as_survey_nonprob()]. A [surveycore::survey_collection]
#'   is also accepted; the output will include a pooled "Total" column and
#'   one column per wave.
#' @param vars <[`tidy-select`][tidyselect::language]> Variable(s) to
#'   tabulate. Use bare column names (`q1`), `c(q1, q2)`, or tidyselect
#'   helpers such as `starts_with("q")`. The question structure of the
#'   selected columns decides the shape of each block: single-response,
#'   select-all-that-apply, or battery. See Details for the three routes.
#'   A column that the design itself names (a weight, a cluster id, a
#'   stratum, an FPC, or a replicate weight) is an error. A column whose
#'   `role` metadata is `"weight"`, `"identifier"`, `"paradata"`, or
#'   `"free_text"` is dropped with one warning that lists every dropped
#'   column. A column with no non-missing value is dropped with a warning.
#'   When every selected column is dropped, the function stops with an
#'   error.
#' @param file_name Path to the output `.xlsx` file. Must end in `.xlsx`.
#' @param conf_level Numeric scalar in `(0, 1)`. Confidence level for
#'   intervals when `variance = "ci"`. Default `0.95`.
#' @param decimals A whole number, 0 or more. Number of decimal places for
#'   displayed percentages. Default `1L`.
#' @param variance One of `NULL`, `"se"`, or `"ci"`. Default `NULL`. The
#'   value is passed to [surveycore::get_freqs()], but it has no visible
#'   effect yet: no cell of the workbook shows a standard error or a
#'   confidence interval, and the `"About"` sheet's glossary carries no
#'   `Confidence intervals` entry at any value.
#' @param show_n Logical. Whether to include an unweighted count column.
#'   Default `TRUE`.
#' @param show_eff_n Logical. Whether to display the effective N in the
#'   percentage column header. Default `FALSE`.
#' @param base_notes Optional named character vector mapping variable names
#'   to base descriptions (e.g.
#'   `c(q5 = "Base: adults who donated (n=425)")`). When a rendered table's
#'   first variable has an entry, its text is written as an italic row
#'   directly under the question title. For sata/battery groups the lookup
#'   key is the group's first member; battery sub-items are keyed by their
#'   own variable names. Default `NULL`.
#'
#'   A variable with no entry falls back to its `universe` metadata, written
#'   as given, with no `Base:` prefix. A select-all or battery block takes the
#'   universe only when every member in the block carries the same text. A
#'   collection takes it only when every wave carries the same text. A caller
#'   entry always wins over the universe, and the unanimity rule does not
#'   apply to it. With no entry and no universe, the block has no base-note
#'   row.
#'
#' @details
#' `export_topline()` runs two stages before it writes any block. The role
#' guard drops the columns of `vars` whose `role` metadata marks them as not
#' substantive. The base-note lookup then resolves the caller's `base_notes`
#' and the `universe` metadata once, for every variable.
#'
#' [surveycore::classify_question_type()] reads the resolved `vars` and
#' returns the value that selects the render route. No argument selects it.
#' There are three routes:
#'
#' - **Single-response.** One block per variable: one row per response
#'   value.
#' - **Select-all-that-apply.** One block per group: one row per item, with
#'   the percentage of respondents who chose it.
#' - **Battery.** One block per group: a preface row, then one sub-block per
#'   item. Each sub-block goes through the single-response route.
#'
#' A select-all or battery group renders once for the whole group, however
#' many of its members `vars` names.
#'
#' A [surveycore::survey_collection] is classified on its first member. Each
#' block then shows one column per wave, plus a pooled `Total` column.
#'
#' `export_topline()` withholds no column. It has no banner and no
#' `min_eff_n`.
#'
#' @section Workbook Layout:
#' The workbook has two sheets. Sheet 1 is `"About"`. It holds the survey
#' metadata block and a glossary of the sample-size terms. A collection gets
#' one metadata block per wave. The sheet has no withheld block, because
#' `export_topline()` withholds nothing. Sheet 2 is `"Topline"`, with one
#' block per variable or per group, in the order of `vars`.
#'
#' **Single-response block.** The rows are, in order:
#'
#' 1. The question text, bold, merged across the block.
#' 2. The base note, italic. Present only when a note resolves.
#' 3. The header row: `Response` in the label column, then the percentage
#'    header, then `N` when `show_n` is `TRUE`. The percentage header reads
#'    `%`, or `%` with `(Eff N=...)` on a second line when `show_eff_n` is
#'    `TRUE`.
#' 4. One row per response value.
#' 5. A `Total` row of `100%` cells, with the total N when `show_n` is
#'    `TRUE`.
#'
#' On a collection the header row has one cell per wave instead, each
#' reading the wave name and `(n=...)`, plus a `Total` cell. These cells show
#' no effective N.
#'
#' **Select-all-that-apply block.** The headings are `Item`, `%` and `N`. The
#' block has one row per item and no `Total` row.
#'
#' **Battery block.** A bold merged preface row and an optional base-note
#' row, then the single-response block once per item. Each sub-block takes the item's variable label as its
#' title.
#'
#' Two facts differ from [export_crosstab()]:
#'
#' - The percentage cells are numbers, not strings.
#' - A base note comes from `base_notes` first, and from a unanimous
#'   `universe` second.
#'
#' @returns `invisible(file_name)`, the path supplied in `file_name`. The
#'   function is called for its side effect: it writes an `.xlsx` file with
#'   two sheets.
#'   - `"About"`, the first sheet: the survey metadata and a glossary of the
#'     two sample-size terms.
#'   - `"Topline"`: one block per variable or per group. Its percentage cells
#'     stay numbers.
#'
#'   The effective N in the percentage header is correct on two-phase and
#'   domain-restricted designs. A block takes its base note from `base_notes`
#'   or, when the caller gives none, from the `universe` metadata.
#'
#' @examples
#' \dontrun{
#' d <- surveycore::as_survey(
#'   data.frame(
#'     q1 = sample(c("Agree", "Neutral", "Disagree"), 200, replace = TRUE),
#'     wt = runif(200, 0.5, 1.5)
#'   ),
#'   weights = wt
#' )
#' export_topline(d, vars = q1, file_name = "topline.xlsx")
#' }
#'
#' @family frequency functions
#' @seealso [export_crosstab()] for output with banner columns,
#'   [surveycore::get_freqs()] for the underlying frequency function,
#'   [surveycore::classify_question_type()] for the classifier that selects
#'   the render route.
#' @export
export_topline <- function(
  design,
  vars,
  file_name,
  conf_level = 0.95,
  decimals = 1L,
  variance = NULL,
  show_n = TRUE,
  show_eff_n = FALSE,
  base_notes = NULL
) {
  rlang::check_installed("surveycore")

  # Inline design-type check BEFORE NSE resolution
  if (
    !(S7::S7_inherits(design, surveycore::survey_base) ||
      S7::S7_inherits(design, surveycore::survey_collection))
  ) {
    cli::cli_abort(
      c(
        "x" = "{.arg design} must be a survey design object.",
        "i" = "Got class {.cls {class(design)}}.",
        "v" = "Use {.fn surveycore::as_survey} to create a design object."
      ),
      class = "surveyreports_error_not_survey_object"
    )
  }

  # NSE resolution
  data_for_select <- if (
    S7::S7_inherits(design, surveycore::survey_collection)
  ) {
    design@surveys[[1L]]@data
  } else {
    design@data
  }
  vars_resolved <- names(tidyselect::eval_select(
    rlang::enquo(vars),
    data_for_select
  ))

  .validate_export_inputs(
    design,
    vars_resolved,
    file_name,
    conf_level,
    decimals
  )
  # The caller's vector is validated alone, before the universe joins it:
  # surveycore metadata is not the caller's error to fix (spec 3.6).
  .validate_base_notes(base_notes)

  # Step 5 of spec 3.11: a column the design names aborts. It runs before the
  # role guard, so a design column that also carries role = "weight" errors
  # and is not dropped with a warning.
  .reject_design_vars(design, vars_resolved, "vars")

  # Step 6 of spec 3.11: the role guard drops a non-substantive `vars` column
  # before classification, so it never forms a question group of its own.
  vars_resolved <- .apply_role_guard(
    design,
    vars_resolved,
    "vars",
    "surveyreports_error_vars_all_dropped"
  )

  resolved_notes <- .resolve_base_notes(design, base_notes)

  # Classify variables (collection: use first wave's design)
  design_for_classify <- if (
    S7::S7_inherits(design, surveycore::survey_collection)
  ) {
    design@surveys[[1L]]
  } else {
    design
  }
  # Step 7 of spec 3.11: all_of() passes the resolved names as a selection, so
  # tidyselect raises no external-vector deprecation warning (spec 2.1).
  classify_out <- surveycore::classify_question_type(
    design_for_classify,
    tidyselect::all_of(vars_resolved)
  )

  # Build frequency frame
  freq_result <- .build_freq_frame(
    design,
    vars_resolved,
    classify_out,
    variance = variance,
    conf_level = conf_level,
    show_eff_n = show_eff_n
  )

  # Step 9 of spec 3.11: the all-NA drop, as in export_crosstab().
  kept <- .apply_all_na_drop(freq_result$frame, vars_resolved, classify_out)
  vars_resolved <- kept$vars
  classify_out <- kept$classify_out

  # Build workbook. The "About" cover sheet comes first. Topline withholds
  # nothing and writes numeric cells, so `withheld`, `min_eff_n`,
  # `has_banner` and `string_cells` keep their defaults. `variance` also
  # keeps its NULL default: no topline cell shows a standard error or an
  # interval, so the glossary carries no `Confidence intervals` entry (spec
  # 2.3, gap 19). `variance` still reaches get_freqs() above.
  wb <- .build_workbook(design, decimals = decimals)
  wb <- openxlsx2::wb_add_worksheet(wb, "Topline", grid_lines = FALSE)
  style <- .build_house_style()

  # Render loop. `n_cols` is the widest block, which sets the widths below.
  groups_done <- character(0)
  current_row <- 1L
  n_cols <- 1L

  for (var in vars_resolved) {
    row_info <- classify_out[classify_out$variable == var, ]
    vtype <- row_info$type
    group_id <- row_info$group

    # Skip if this group was already rendered (sata/battery only)
    if (vtype != "single" && as.character(group_id) %in% groups_done) {
      next
    }

    if (vtype == "single") {
      var_frame <- freq_result$frame[freq_result$frame$variable == var, ]
      result <- .render_topline_single(
        wb,
        "Topline",
        var_frame,
        current_row,
        show_n,
        show_eff_n,
        decimals,
        freq_result$suppressed,
        resolved_notes,
        style = style
      )
    } else if (vtype == "sata") {
      group_vars <- classify_out$variable[classify_out$group == group_id]
      var_frame <- freq_result$frame[
        freq_result$frame$variable %in% group_vars,
      ]
      result <- .render_topline_sata(
        wb,
        "Topline",
        var_frame,
        current_row,
        show_n,
        show_eff_n,
        decimals,
        freq_result$suppressed,
        resolved_notes,
        style = style
      )
      groups_done <- c(groups_done, as.character(group_id))
    } else {
      # battery
      group_vars <- classify_out$variable[classify_out$group == group_id]
      var_frame <- freq_result$frame[
        freq_result$frame$variable %in% group_vars,
      ]
      result <- .render_topline_battery(
        wb,
        "Topline",
        var_frame,
        current_row,
        show_n,
        show_eff_n,
        decimals,
        freq_result$suppressed,
        resolved_notes,
        style = style
      )
      groups_done <- c(groups_done, as.character(group_id))
    }

    wb <- result$wb
    current_row <- result$next_row + 1L
    n_cols <- max(n_cols, result$n_cols)
  }

  # The topline widths, set once for the sheet (spec 3.21.4): column A 44,
  # every data column 10. The sheet has no freeze pane.
  wb <- openxlsx2::wb_set_col_widths(
    wb,
    sheet = "Topline",
    cols = seq_len(n_cols),
    widths = .topline_widths(n_cols, style)
  )

  openxlsx2::wb_save(wb, file_name)
  invisible(file_name)
}

# -- Render helpers ---------------------------------------------------------------

# The three routes write their values and merges, build a layout record of
# the rows they wrote, and style each table once with .write_block_style()
# (spec 3.21.4, spec 3.21.7). Each returns list(wb = , next_row = ,
# n_cols = ), where n_cols is the block's column count, which
# export_topline() reads to set the widths. `style` is .build_house_style().
# `item_heading` is TRUE when .render_topline_battery() calls the single route
# for one item: the title row is then the item heading.
#' @keywords internal
#' @noRd
.render_topline_single <- function(
  wb,
  sheet,
  frame,
  start_row,
  show_n,
  show_eff_n,
  decimals,
  suppressed,
  base_notes = NULL,
  item_heading = FALSE,
  style = .build_house_style()
) {
  question_text <- frame$question_text[[1L]]

  # Detect collection mode (wave columns present)
  has_waves <- any(frame$subgroup_type == "wave")

  # Ordered subgroup labels
  all_labels <- unique(frame$subgroup_label)
  non_total <- all_labels[all_labels != "Total"]
  sub_labels <- c("Total", non_total)

  # Response values (from total rows, in order)
  total_rows <- frame[frame$subgroup_type == "total", ]
  values <- unique(total_rows$value)

  # Column count
  if (has_waves) {
    n_cols <- 1L + length(sub_labels)
  } else {
    n_cols <- 1L + 1L + as.integer(show_n)
  }

  # Row 1: question text, merged across the block
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = question_text,
    start_row = start_row,
    start_col = 1L
  )
  if (n_cols > 1L) {
    wb <- openxlsx2::wb_merge_cells(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = start_row, cols = 1L:n_cols)
    )
  }

  # Optional base-note row directly under the title
  base_note <- .base_note_for(frame, base_notes)
  note_shift <- if (is.null(base_note)) 0L else 1L
  if (note_shift == 1L) {
    wb <- .write_base_note(wb, sheet, base_note, start_row + 1L, n_cols)
  }

  # Column headers
  header_row <- start_row + note_shift + 1L
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = "Response",
    start_row = header_row,
    start_col = 1L
  )

  if (has_waves) {
    for (i in seq_along(sub_labels)) {
      label <- sub_labels[[i]]
      data_col <- 1L + i

      if (label == "Total") {
        # The pooled Total has no effective N, so the heading never carries
        # one (spec 2.3, spec 4.2).
        header_txt <- "Total"
      } else {
        wave_n <- sum(frame$n[frame$subgroup_label == label], na.rm = TRUE)
        header_txt <- paste0(
          label,
          "\n(n=",
          formatC(wave_n, format = "d", big.mark = ","),
          ")"
        )
      }

      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = header_txt,
        start_row = header_row,
        start_col = data_col
      )
    }
  } else {
    # Under show_eff_n, .build_freq_frame() puts the full design's effective N
    # from .resolve_eff_n() on every "total" row, so the value is never NA.
    pct_header <- if (show_eff_n) {
      eff_val <- frame$eff_n[frame$subgroup_type == "total"][[1L]]
      paste0(
        "%\n(Eff N=",
        formatC(round(eff_val), format = "d", big.mark = ","),
        ")"
      )
    } else {
      "%"
    }

    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = pct_header,
      start_row = header_row,
      start_col = 2L
    )
    if (show_n) {
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = "N",
        start_row = header_row,
        start_col = 3L
      )
    }
  }

  # Data rows
  data_start <- header_row + 1L

  for (j in seq_along(values)) {
    val <- values[[j]]
    row_num <- data_start + j - 1L

    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = val,
      start_row = row_num,
      start_col = 1L
    )

    if (has_waves) {
      for (i in seq_along(sub_labels)) {
        label <- sub_labels[[i]]
        data_col <- 1L + i
        if (label == "Total") {
          pct_row <- total_rows[total_rows$value == val, ]
        } else {
          pct_row <- frame[frame$subgroup_label == label & frame$value == val, ]
        }
        pct_val <- if (nrow(pct_row) > 0L) {
          round(pct_row$pct[[1L]] * 100, decimals)
        } else {
          NA_real_
        }
        wb <- openxlsx2::wb_add_data(
          wb,
          sheet = sheet,
          x = pct_val,
          start_row = row_num,
          start_col = data_col
        )
      }
    } else {
      pct_row <- total_rows[total_rows$value == val, ]
      pct_val <- if (nrow(pct_row) > 0L) {
        round(pct_row$pct[[1L]] * 100, decimals)
      } else {
        NA_real_
      }
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = pct_val,
        start_row = row_num,
        start_col = 2L
      )
      if (show_n) {
        n_val <- if (nrow(pct_row) > 0L) pct_row$n[[1L]] else NA_integer_
        wb <- openxlsx2::wb_add_data(
          wb,
          sheet = sheet,
          x = n_val,
          start_row = row_num,
          start_col = 3L
        )
      }
    }
  }

  # Total row
  total_row_num <- data_start + length(values)
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = "Total",
    start_row = total_row_num,
    start_col = 1L
  )
  if (has_waves) {
    for (i in seq_along(sub_labels)) {
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = "100%",
        start_row = total_row_num,
        start_col = 1L + i
      )
    }
  } else {
    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = "100%",
      start_row = total_row_num,
      start_col = 2L
    )
    if (show_n) {
      total_n <- sum(total_rows$n[!duplicated(total_rows$value)], na.rm = TRUE)
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = total_n,
        start_row = total_row_num,
        start_col = 3L
      )
    }
  }

  layout <- .topline_layout(
    n_cols,
    style,
    title = start_row,
    title_text = question_text,
    item_heading = item_heading,
    note = if (note_shift == 1L) start_row + 1L else integer(0),
    note_text = if (note_shift == 1L) base_note else character(0),
    heading = header_row,
    body = seq.int(data_start, length.out = length(values)),
    total = total_row_num,
    n_col = if (!has_waves && show_n) 3L else integer(0)
  )
  wb <- .write_block_style(wb, sheet, layout, style)

  # Suppression footnote (unreachable from export_topline(); used by export_crosstab())
  next_row <- total_row_num + 1L
  # nocov start
  if (nrow(suppressed) > 0L) {
    wb <- .write_suppression_footnote(wb, sheet, suppressed, next_row)
    next_row <- next_row + nrow(suppressed)
  }
  # nocov end

  list(wb = wb, next_row = next_row, n_cols = n_cols)
}

#' @keywords internal
#' @noRd
.render_topline_sata <- function(
  wb,
  sheet,
  frame,
  start_row,
  show_n,
  show_eff_n,
  decimals,
  suppressed,
  base_notes = NULL,
  style = .build_house_style()
) {
  question_text <- .group_header_text(frame)
  sata_vars <- unique(frame$variable)

  n_cols <- 1L + 1L + as.integer(show_n)

  # Row 1: question preface, merged across the block
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = question_text,
    start_row = start_row,
    start_col = 1L
  )
  if (n_cols > 1L) {
    wb <- openxlsx2::wb_merge_cells(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = start_row, cols = 1L:n_cols)
    )
  }

  # Optional base-note row directly under the title
  base_note <- .base_note_for(frame, base_notes)
  note_shift <- if (is.null(base_note)) 0L else 1L
  if (note_shift == 1L) {
    wb <- .write_base_note(wb, sheet, base_note, start_row + 1L, n_cols)
  }

  # Column headers
  header_row <- start_row + note_shift + 1L
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = "Item",
    start_row = header_row,
    start_col = 1L
  )
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = "%",
    start_row = header_row,
    start_col = 2L
  )
  if (show_n) {
    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = "N",
      start_row = header_row,
      start_col = 3L
    )
  }

  # Data rows: one row per SATA item, pct for the item's chosen value
  # (code 1), with true-zero handling (see .sata_pct_cell())
  data_start <- header_row + 1L
  for (j in seq_along(sata_vars)) {
    var <- sata_vars[[j]]
    row_num <- data_start + j - 1L

    item_label <- frame$var_label[frame$variable == var][[1L]]
    pct_val <- .sata_pct_cell(
      frame,
      var,
      .total_col_group(),
      "Total",
      decimals
    )

    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = item_label,
      start_row = row_num,
      start_col = 1L
    )
    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = pct_val,
      start_row = row_num,
      start_col = 2L
    )
    if (show_n) {
      n_val <- .sata_n_cell(frame, var)
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = n_val,
        start_row = row_num,
        start_col = 3L
      )
    }
  }

  # A SATA block has no Total row: the box ends at the last item row.
  layout <- .topline_layout(
    n_cols,
    style,
    title = start_row,
    title_text = question_text,
    note = if (note_shift == 1L) start_row + 1L else integer(0),
    note_text = if (note_shift == 1L) base_note else character(0),
    heading = header_row,
    body = seq.int(data_start, length.out = length(sata_vars)),
    n_col = if (show_n) 3L else integer(0)
  )
  wb <- .write_block_style(wb, sheet, layout, style)

  next_row <- data_start + length(sata_vars)
  # nocov start
  if (nrow(suppressed) > 0L) {
    wb <- .write_suppression_footnote(wb, sheet, suppressed, next_row)
    next_row <- next_row + nrow(suppressed)
  }
  # nocov end

  list(wb = wb, next_row = next_row, n_cols = n_cols)
}

#' @keywords internal
#' @noRd
.render_topline_battery <- function(
  wb,
  sheet,
  frame,
  start_row,
  show_n,
  show_eff_n,
  decimals,
  suppressed,
  base_notes = NULL,
  style = .build_house_style()
) {
  question_text <- .group_header_text(frame)
  bat_vars <- unique(frame$variable)

  # Row 1: battery preface, merged across the block
  n_cols <- 1L + 1L + as.integer(show_n)
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = question_text,
    start_row = start_row,
    start_col = 1L
  )
  if (n_cols > 1L) {
    wb <- openxlsx2::wb_merge_cells(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = start_row, cols = 1L:n_cols)
    )
  }

  current_row <- start_row + 1L

  # The topline battery writes each sub-item as its own table, and a caller
  # note stays keyed by the sub-item's own variable name, as before. The
  # universe is a statement about the whole block (spec 3.6), so it is
  # judged once, by the battery unanimity rule, and written once under the
  # preface. Reading chosen where the spec is silent: the block row follows
  # .base_note_for() on the whole frame, so a caller entry on the first
  # member wins it. That entry is already written under its own sub-item, so
  # the block row is skipped rather than written twice.
  block_note <- if (bat_vars[[1L]] %in% names(base_notes$caller)) {
    NULL
  } else {
    .base_note_for(frame, base_notes)
  }
  if (!is.null(block_note)) {
    wb <- .write_base_note(wb, sheet, block_note, current_row, n_cols)
    current_row <- current_row + 1L
  }

  # The preface and its base note stand alone: no heading row, so no box and
  # no rule (spec 3.21.4).
  preface <- .topline_layout(
    n_cols,
    style,
    title = start_row,
    title_text = question_text,
    note = if (is.null(block_note)) integer(0) else start_row + 1L,
    note_text = if (is.null(block_note)) character(0) else block_note
  )
  wb <- .write_block_style(wb, sheet, preface, style)
  item_notes <- if (is.null(base_notes)) {
    NULL
  } else {
    list(caller = base_notes$caller, universe = character(0))
  }

  for (var in bat_vars) {
    var_frame <- frame[frame$variable == var, ]

    # Use var_label as the question_text for each sub-item
    var_label_val <- var_frame$var_label[[1L]]
    var_frame$question_text <- var_label_val

    # Each sub-item takes the caller's note keyed by its own variable name,
    # and no universe: the block row above carries that.
    result <- .render_topline_single(
      wb,
      sheet,
      var_frame,
      current_row,
      show_n,
      show_eff_n,
      decimals,
      suppressed[integer(0), ], # no per-item footnote
      item_notes,
      item_heading = TRUE,
      style = style
    )
    wb <- result$wb
    current_row <- result$next_row + 1L
  }

  next_row <- current_row
  # nocov start
  if (nrow(suppressed) > 0L) {
    wb <- .write_suppression_footnote(wb, sheet, suppressed, next_row)
    next_row <- next_row + nrow(suppressed)
  }
  # nocov end

  list(wb = wb, next_row = next_row, n_cols = n_cols)
}

# The layout record of one topline table, for .write_block_style() (spec
# 3.21.7). Column 1 is the label column, and the widths are those of
# .topline_widths(). A role left out has no row.
#' @keywords internal
#' @noRd
.topline_layout <- function(
  n_cols,
  style,
  title,
  title_text,
  item_heading = FALSE,
  note = integer(0),
  note_text = character(0),
  heading = integer(0),
  body = integer(0),
  total = integer(0),
  n_col = integer(0)
) {
  list(
    kind = "topline",
    n_cols = n_cols,
    widths = .topline_widths(n_cols, style),
    title = title,
    title_text = title_text,
    item_heading = item_heading,
    note = note,
    note_text = as.character(note_text),
    heading = heading,
    body = body,
    total = total,
    n_col = n_col
  )
}

# The widths of the first `n_cols` columns of the "Topline" sheet (spec
# 3.21.4): column A 44, then 10 for each data column.
#' @keywords internal
#' @noRd
.topline_widths <- function(n_cols, style) {
  c(style$widths$label, rep(style$widths$topline_data, n_cols - 1L))
}
