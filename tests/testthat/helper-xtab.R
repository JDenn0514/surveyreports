# Fixtures and readers for the test-export-crosstab-*.R files.
#
# These definitions were the top-level helpers of test-export-crosstab.R
# before it was split by section. They keep the order they had there. The
# file name sorts after the other helper files, so a constant here can use
# one defined in helper-house-style.R.

# Adds a labelled numeric banner `gen` (codes 1 and 2, some NA) to a design.
add_labelled_banner <- function(d) {
  n <- nrow(d@data)
  d@data$gen <- rep(c(1, 2, NA, 2, 1), length.out = n)
  surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2))
}

# Sets one role payload of each shape that surveycore accepts unchanged.
add_role_payloads <- function(d) {
  surveycore::set_var_extra(
    d,
    q1 = list(role = "item"),
    q2 = list(role = c("item", "demographic")),
    y1 = list(role = 3L),
    y2 = list(role = character(0)),
    y3 = list(other = "x"),
    group = list(role = "banana")
  )
}

# Calls the role guard on vars with the vars empty class.
guard_vars <- function(d, cols) {
  surveyreports:::.apply_role_guard(
    d,
    cols,
    "vars",
    "surveyreports_error_vars_all_dropped"
  )
}

# A workbook with one empty sheet named "S".
ss_workbook <- function() {
  openxlsx2::wb_add_worksheet(openxlsx2::wb_workbook(), "S")
}

ss_counts <- function() {
  tibble::tibble(
    level = c("Total", "Male", "Female"),
    n = c(200L, 120L, 80L),
    n_eff = c(185.43, 110.06, 72.35)
  )
}

# The display label of each dataset key, in surveycore's canonical key order.
cover_key_labels <- c(
  survey_name = "Survey",
  data_name = "Dataset",
  vendor = "Vendor",
  field_start = "Field start",
  field_end = "Field end",
  field_period = "Field period"
)

# An in-memory workbook with its cover sheet written from `...`.
cover_workbook <- function(design, ...) {
  args <- utils::modifyList(
    list(
      withheld = NULL,
      min_eff_n = NULL,
      has_banner = FALSE,
      string_cells = FALSE,
      decimals = 1L,
      variance = NULL
    ),
    list(...)
  )
  wb <- openxlsx2::wb_add_worksheet(openxlsx2::wb_workbook(), "About")
  surveyreports:::.write_cover_sheet(
    wb,
    design,
    args$withheld,
    args$min_eff_n,
    args$has_banner,
    args$string_cells,
    args$decimals,
    args$variance
  )
}

cover_withheld <- function() {
  tibble::tibble(
    level = c("Female", "Other"),
    banner_var = c("gen", "gen"),
    n_eff = c(18.347, 4)
  )
}

# The `Why a column is missing` entry at one floor. The entry states the
# minimum as a number, in the form format(scientific = FALSE, trim = TRUE)
# writes it (spec 3.15, gap 14).
glossary_missing_text <- function(min_eff_n) {
  paste(
    "A subgroup whose effective sample size falls below the minimum is not",
    "shown. The minimum for this workbook is an effective sample size of",
    paste0(format(min_eff_n, scientific = FALSE, trim = TRUE), "."),
    "The test is on the size of the subgroup itself, not on how many of its",
    "members answered any one question, so a question that many people",
    "skipped can still be shown for a subgroup that clears the minimum."
  )
}

# The dash sentence of the `Percentages` entry, word for word (spec 3.15,
# gap 17). It closes the entry at every `decimals` value.
glossary_dash_sentence <- paste(
  "A dash means nobody in that column answered the question, or it was",
  "never asked there."
)

glossary_text <- list(
  unweighted = paste(
    "The number of people who answered. It does not change when weights are",
    "applied. Report text writes this as N for the full sample and n for a",
    "subgroup."
  ),
  ess = paste(
    "The sample size left after weighting. Weights make some people count",
    "for more than others, and that costs precision, so this number is",
    "smaller than the unweighted sample size — the more the weights vary,",
    "the smaller it gets. It adjusts for the weights alone. It does not",
    "adjust for clustered sampling, so on a clustered survey the true",
    "precision is lower than this number suggests."
  ),
  missing = glossary_missing_text(100),
  pct = paste(
    "Each percentage is based on the people who answered that question,",
    "which can be fewer than the sample size shown above the table. A value",
    "that is not zero but rounds to zero at the shown precision reads <0.1%.",
    "A value below 100 that rounds to 100 reads >99.9%. A true zero reads",
    "0%.",
    glossary_dash_sentence
  ),
  ci = paste(
    "The interval is a normal approximation. For a very rare or a",
    "near-unanimous answer a bound can fall below 0 percent or rise above 100",
    "percent. That is a property of the approximation, not a count of people."
  )
)

# A design whose q1, SATA, battery and banner columns carry variable labels,
# so the missing-label warning does not fire in a test about base notes.
note_design <- function(d) {
  surveycore::set_var_label(
    d,
    q1 = "Question one",
    group = "Group",
    sata_a = "Option A",
    sata_b = "Option B",
    sata_c = "Option C",
    bat_1 = "Item one",
    bat_2 = "Item two",
    bat_3 = "Item three"
  )
}

# Column A of one sheet, as a character vector indexed by sheet row.
sheet_col_a <- function(path, sheet) {
  df <- openxlsx2::wb_to_df(
    path,
    sheet = sheet,
    col_names = FALSE,
    cols = 1L,
    skip_empty_rows = FALSE
  )
  as.character(df[[1L]])
}

# Writes the battery block for one design and returns column A of its sheet.
battery_col_a <- function(d, out, base_notes = NULL) {
  if (file.exists(out)) {
    file.remove(out)
  }
  xt_shared(crosstab_quiet(
    d,
    vars = c(bat_1, bat_2, bat_3),
    banner = group,
    file_name = out,
    base_notes = base_notes,
    min_eff_n = 0
  ))
  sheet_col_a(out, "bat_1")
}

# A design whose q1, q2, group, SATA and battery columns carry variable
# labels, so the missing-label warning does not fire in a guard test. A block
# is found by its title or its sheet.
guard_design <- function(d) {
  surveycore::set_var_label(
    note_design(d),
    q2 = "Question two"
  )
}

# The sheet names of a written workbook, without the "About" cover sheet.
data_sheets <- function(path) {
  setdiff(openxlsx2::wb_load(path)$sheet_names, "About")
}

# Adds two banner columns: the labelled `gen` of add_labelled_banner() and a
# character `reg`, labelled "Gender" and "Region".
add_gen_reg <- function(d) {
  d <- add_labelled_banner(d)
  d@data$reg <- rep(c("North", "South"), length.out = nrow(d@data))
  surveycore::set_var_label(d, gen = "Gender", reg = "Region")
}

# Every row of one sheet as a data frame, blank rows kept.
sheet_rows <- function(path, sheet) {
  openxlsx2::wb_to_df(
    path,
    sheet = sheet,
    col_names = FALSE,
    skip_empty_rows = FALSE
  )
}

# The labelled `gen` banner of the test-spec: 180 Male rows, then 20 Female
# rows, coded 1 and 2, with the variable label "Gender". q1 and the SATA and
# battery columns carry labels too, so no missing-label warning fires.
add_gen_fixture <- function(d) {
  d <- guard_design(d)
  d@data$gen <- c(rep(1, 180), rep(2, 20))
  d <- surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2))
  surveycore::set_var_label(d, gen = "Gender")
}

# The floor for the withholding tests. The test-spec names 100, which puts
# Female below the floor and Male above it on three designs. The twophase
# design keeps 107 of the 180 Male rows in phase 2, for an effective N of
# 99.2, so at 100 its Male level is withheld too. At 50 every design
# withholds Female (effective N 18.1 or less) and keeps Male (99.2 or more),
# and both levels sit clear of the floor.
gen_floor <- 50

# The oracle row of one gen level: n and n_eff from surveycore.
gen_oracle <- function(d, level) {
  ref <- suppressWarnings(
    surveycore::get_effective_n(d, group = gen),
    classes = c(
      "surveycore_warning_small_cell",
      "surveycore_warning_nonprob_srs_fallback"
    )
  )
  ref[as.character(ref$gen) == level, ]
}

# Writes the q1 crosstab of a gen-fixture design over banner = gen.
write_gen_q1 <- function(d, path, min_eff_n) {
  if (file.exists(path)) {
    file.remove(path)
  }
  xt_shared(crosstab_quiet(
    d,
    vars = q1,
    banner = gen,
    file_name = path,
    min_eff_n = min_eff_n
  ))
}

# The row index of the heading row: the first row whose column A reads
# `label`.
heading_index <- function(rows, label = "Response") {
  match(label, as.character(rows[[1L]]))
}

# The heading row of one block, as a character vector, blank cells NA.
heading_cells <- function(path, sheet, label = "Response") {
  rows <- sheet_rows(path, sheet)
  as.character(unlist(rows[heading_index(rows, label), ]))
}

# The cells of one heading's column, from the first row under the heading row
# through the last written row of column A, as text.
column_cells <- function(path, sheet, heading) {
  rows <- sheet_rows(path, sheet)
  h <- heading_index(rows)
  j <- match(heading, as.character(unlist(rows[h, ])))
  last <- max(which(!is.na(as.character(rows[[1L]]))))
  as.character(rows[[j]][seq.int(h + 1L, last)])
}

# The number of columns the gen spanner spans: 1 when its cell is not merged,
# else the width of its merged range. The spanner reads the variable label,
# "Gender" (spec 3.8). The match also accepts the column name, "gen".
spanner_width <- function(path, sheet) {
  rows <- sheet_rows(path, sheet)
  spanner_row <- heading_index(rows) - 1L
  col <- which(
    as.character(unlist(rows[spanner_row, ])) %in% c("gen", "Gender")
  )
  wb <- openxlsx2::wb_load(path)
  ws <- wb$worksheets[[match(sheet, wb$get_sheet_names())]]
  refs <- regmatches(
    ws$mergeCells,
    regexpr("(?<=ref=\")[^\"]+", ws$mergeCells, perl = TRUE)
  )
  for (ref in refs) {
    ends <- strsplit(ref, ":", fixed = TRUE)[[1L]]
    cols <- openxlsx2::col2int(gsub("[0-9]", "", ends))
    row <- as.integer(gsub("[A-Z]", "", ends[[1L]]))
    if (row == spanner_row && col >= cols[[1L]] && col <= cols[[2L]]) {
      return(cols[[2L]] - cols[[1L]] + 1L)
    }
  }
  1L
}

# The labelled `reg` banner of the test-spec: codes 1 and 2, labelled North
# and South, with the variable label "Region".
add_reg_fixture <- function(d) {
  d@data$reg <- c(rep(1, 120), rep(2, 80))
  d <- surveycore::set_val_labels(d, reg = c(North = 1, South = 2))
  surveycore::set_var_label(d, reg = "Region")
}

# A factor banner `lik` whose level order is not alphabetical, with the
# variable label "Likert". The levels repeat in a fixed order, so every design
# holds every level in its tabulated rows.
add_lik_fixture <- function(d) {
  d@data$lik <- factor(
    rep(c("Low", "Medium", "High"), length.out = nrow(d@data)),
    levels = c("Low", "Medium", "High")
  )
  surveycore::set_var_label(d, lik = "Likert")
}

# A banner `nolab` with no variable label. Its values alternate, so every
# design holds both levels.
add_nolab_fixture <- function(d) {
  d@data$nolab <- rep(c("x", "y"), length.out = nrow(d@data))
  d
}

# The duplicate-label fixture: the labelled `gen` banner with one label,
# Female, on the codes 2 and 3.
add_duplicate_label <- function(d) {
  d <- add_gen_fixture(d)
  surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2, Female = 3))
}

# The two-unlabelled-codes fixture: `gen` holds the codes 1, 2 and 3, and only
# code 1 carries a label. surveycore warns about the unlabelled codes when
# the labels are set. That warning is fixture setup, not the behavior under
# test.
add_unlabelled_codes <- function(d) {
  d <- add_gen_fixture(d)
  d@data$gen <- c(rep(1, 100), rep(2, 50), rep(3, 50))
  suppressWarnings(
    surveycore::set_val_labels(d, gen = c(Male = 1)),
    classes = "surveycore_warning_missing_labels"
  )
}

# A column all-NA inside group A only, with a variable label, so the
# missing-label warning does not fire when the column is kept.
add_dom_na <- function(d) {
  d@data$dom_na <- ifelse(d@data$group == "A", NA_character_, d@data$q1)
  surveycore::set_var_label(d, dom_na = "Asked outside group A")
}

# Sets each named column to all-NA integers. The SATA and battery metadata of
# the generator stays on the column.
set_all_na <- function(d, cols) {
  for (col in cols) {
    d@data[[col]] <- NA_integer_
  }
  d
}

# Removes the file at `path` when it exists, so the next assertion reads the
# file that the next call writes, or its absence.
fresh_path <- function(path) {
  if (file.exists(path)) {
    file.remove(path)
  }
  invisible(path)
}

# The spanner row of the first block of a sheet: the row above its heading
# row, as a character vector, blank cells NA.
spanner_cells <- function(path, sheet, label = "Response") {
  rows <- sheet_rows(path, sheet)
  as.character(unlist(rows[heading_index(rows, label) - 1L, ]))
}

# Every non-blank cell of one sheet, as a character vector.
sheet_text <- function(path, sheet) {
  cells <- as.character(unlist(sheet_rows(path, sheet)))
  cells[!is.na(cells)]
}

# Writes the q1 crosstab of the gen and reg fixtures, crossed.
write_gen_reg_crossed <- function(d, path) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = q1,
    banner = c(gen, reg),
    interactions = list(c("gen", "reg")),
    file_name = path,
    min_eff_n = 0
  ))
}

# The crossed levels of the gen and reg fixtures in code order, gen varying
# fastest within each reg level, less every cell that holds no row of the
# design. The order is built from the codes, not from the labels.
crossed_code_order <- function(d) {
  gen_lab <- c(Male = 1, Female = 2)
  reg_lab <- c(North = 1, South = 2)
  # expand.grid() varies its first argument fastest.
  grid <- expand.grid(gen = gen_lab, reg = reg_lab)
  observed <- unique(paste(d@data$gen, d@data$reg))
  grid <- grid[paste(grid$gen, grid$reg) %in% observed, ]
  paste(
    names(gen_lab)[match(grid$gen, gen_lab)],
    names(reg_lab)[match(grid$reg, reg_lab)],
    sep = " \u00d7 "
  )
}

# The percentage a written cell holds, as a number, whether the cell stores
# a number or a string such as "41.2%".
cell_pct <- function(x) {
  as.numeric(sub("%", "", as.character(x), fixed = TRUE))
}

# The oracle of each crossed gen x reg cell, from surveycore, over a column
# built here from the two fixtures' value labels.
cross_oracle <- function(d) {
  gen_lab <- c("Male", "Female")[d@data$gen]
  reg_lab <- c("North", "South")[d@data$reg]
  d@data$cross <- paste(gen_lab, reg_lab, sep = " × ")
  ref <- suppressWarnings(
    surveycore::get_effective_n(d, group = cross),
    classes = c(
      "surveycore_warning_small_cell",
      "surveycore_warning_nonprob_srs_fallback"
    )
  )
  tibble::tibble(level = as.character(ref$cross), n_eff = ref$n_eff)
}

# A floor between the smallest crossed cell and the next one, rounded to a
# whole number, so at least one cell falls below it and at least one clears
# it on every design.
cross_floor <- function(ref) {
  sorted <- sort(ref$n_eff)
  round((sorted[[1L]] + sorted[[2L]]) / 2)
}

# Writes the q1 crosstab of the gen and reg fixtures, crossed, at a floor.
write_crossed_at <- function(d, path, min_eff_n, ...) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = q1,
    banner = c(gen, reg),
    interactions = list(c("gen", "reg")),
    file_name = path,
    min_eff_n = min_eff_n,
    ...
  ))
}

# The expected withheld line of one subgroup, built here from the wording of
# spec 3.14: the subgroup, its banner variable and its effective N at one
# decimal, and no raw N.
withheld_line <- function(level, banner_var, n_eff, floor_n) {
  paste0(
    "\"",
    level,
    "\" (",
    banner_var,
    ") withheld: effective sample size ",
    formatC(n_eff, format = "f", digits = 1L),
    ", below the minimum of ",
    floor_n,
    "."
  )
}

# The withheld lines of the About sheet: column B of each `Not shown` row.
about_withheld <- function(path) {
  about <- about_sheet(path)
  about$B[about$A %in% "Not shown"]
}

# The line rows of the About sheet's withheld block, read by position: every
# row from the one under `Minimum effective sample size` down to the blank
# row that closes the block. Column A of each should read `Not shown`.
about_withheld_rows <- function(path) {
  about <- about_sheet(path)
  first <- match("Minimum effective sample size", about$A) + 1L
  blank <- which(is.na(about$A) & is.na(about$B))
  last <- min(blank[blank > first]) - 1L
  about[seq.int(first, last), ]
}

# Whether any cell of columns A or B of an About frame holds `text`.
about_holds <- function(about, text) {
  any(grepl(text, c(about$A, about$B), fixed = TRUE))
}

# The full sample's effective N, from surveycore.
full_oracle <- function(d) {
  suppressWarnings(
    surveycore::get_effective_n(d),
    classes = c(
      "surveycore_warning_small_cell",
      "surveycore_warning_nonprob_srs_fallback"
    )
  )$n_eff
}

# The class of a captured warning, read from the fixed wording of its first
# line. testing.md forbids a calling handler in a test, and
# testthat::capture_warnings() returns the messages in order but not the
# conditions, so each class is matched by a phrase only its message holds.
warning_class_of <- function(msg) {
  phrases <- c(
    role_dropped = "for a non-substantive role",
    unknown_role = "with an unrecognized role",
    missing_variable_label = "no variable_label",
    all_na_dropped = "with no non-missing value",
    subgroup_withheld = "are withheld.",
    banner_all_withheld = "Every subgroup of",
    full_sample_below_min = "of the full sample"
  )
  first_line <- strsplit(msg, "\n", fixed = TRUE)[[1L]][[1L]]
  hit <- vapply(
    phrases,
    function(p) grepl(p, first_line, fixed = TRUE),
    logical(1L)
  )
  paste0("surveyreports_warning_", names(phrases)[hit])
}

# Writes the gen-fixture crosstab of `vars` at gen_floor under one
# withheld_note value. Female is withheld, so the call warns; the warning is
# asserted by XV-03 and absorbed here.
write_gen_note <- function(d, path, note, vars, layout = "per_question") {
  fresh_path(path)
  suppressWarnings(
    xt_shared(crosstab_quiet(
      d,
      vars = tidyselect::all_of(vars),
      banner = gen,
      file_name = path,
      layout = layout,
      min_eff_n = gen_floor,
      withheld_note = note
    )),
    classes = "surveyreports_warning_subgroup_withheld"
  )
}

# The last written cell of column A of one sheet.
last_col_a <- function(path, sheet) {
  col_a <- sheet_col_a(path, sheet)
  col_a[[max(which(!is.na(col_a)))]]
}

# TRUE when the cell's resolved font is bold. A cell with no style of its own
# takes style 0, the workbook default. test-export-topline.R holds the same
# helper; helper-export.R is outside this change.
cell_is_bold <- function(wb, sheet, dims) {
  style <- unname(openxlsx2::wb_get_cell_style(wb, sheet, dims))
  style_id <- if (is.na(style) || !nzchar(style)) 0L else as.integer(style)
  xf <- wb$styles_mgr$styles$cellXfs[[style_id + 1L]]
  font_id <- as.integer(sub('.*fontId="([0-9]+)".*', "\\1", xf))
  font <- wb$styles_mgr$styles$fonts[[font_id + 1L]]
  grepl("<b/>|<b val=\"1\"/>|<b val=\"true\"/>", font)
}

# A one-row design: surveycore builds no design from one row, so the domain
# keeps one row, a phase-2 row so that the twophase design tabulates it.
# surveycore warns that the banner then holds one level; that warning is
# fixture setup and is muffled.
one_row_design <- function(d) {
  d <- guard_design(d)
  k <- which(d@data$in_phase2)[[1L]]
  d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- seq_len(nrow(d@data)) == k
  d
}

ss_labels <- c("Unweighted sample size", "Effective sample size")

# The rows of one block below its heading row that hold an estimate: column A
# is not a sample-size label, and the first data column, `first_col`, holds a
# value.
estimate_rows <- function(rows, h, first_col) {
  below <- rows[seq.int(h + 1L, nrow(rows)), , drop = FALSE]
  keep <- !as.character(below[[1L]]) %in% ss_labels &
    !is.na(below[[first_col]])
  below[keep, , drop = FALSE]
}

# The surveycore warnings an oracle call raises on the fixture designs. They
# are about the oracle call, not about the code under test.
oracle_classes <- c(
  "surveycore_warning_small_cell",
  "surveycore_warning_nonprob_srs_fallback"
)

# The get_freqs() frame of one variable: its response values, in order, and
# the unweighted count of each.
oracle_freqs <- function(d, var) {
  suppressWarnings(
    surveycore::get_freqs(d, !!rlang::sym(var)),
    classes = oracle_classes
  )
}

# The number of response values of one variable, from surveycore.
n_values <- function(d, var) {
  nrow(oracle_freqs(d, var))
}

# Writes the q1 crosstab of a guard-design over banner = group, with no
# subgroup withheld, and returns the path. `...` reaches export_crosstab().
write_group_q1 <- function(d, path, ...) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    guard_design(d),
    vars = q1,
    banner = group,
    file_name = path,
    min_eff_n = 0,
    ...
  ))
  path
}

# The resolved font of one cell: whether it is italic, and its size. A cell
# with no style of its own takes style 0, the workbook default.
cell_font <- function(wb, sheet, dims) {
  style <- unname(openxlsx2::wb_get_cell_style(wb, sheet, dims))
  style_id <- if (is.na(style) || !nzchar(style)) 0L else as.integer(style)
  xf <- wb$styles_mgr$styles$cellXfs[[style_id + 1L]]
  font_id <- as.integer(sub('.*fontId="([0-9]+)".*', "\\1", xf))
  font <- wb$styles_mgr$styles$fonts[[font_id + 1L]]
  list(
    italic = grepl("<i/>|<i val=\"1\"/>|<i val=\"true\"/>", font),
    size = as.numeric(sub('.*<sz val="([0-9.]+)".*', "\\1", font))
  )
}

# The stored width of each column of one sheet, read after wb_load(), as the
# integer part. openxlsx2 1.28 stores a set width w as w + 0.711, so the
# integer part is the width that was set. A column with no stored width is
# NA. The vector is indexed by column number.
col_widths <- function(path, sheet) {
  wb <- openxlsx2::wb_load(path)
  attrs <- wb$worksheets[[match(sheet, wb$get_sheet_names())]]$cols_attr
  out <- rep(NA_integer_, 0L)
  for (a in attrs) {
    from <- as.integer(sub('.*min="([0-9]+)".*', "\\1", a))
    to <- as.integer(sub('.*max="([0-9]+)".*', "\\1", a))
    if (!grepl('width="', a, fixed = TRUE)) {
      next
    }
    width <- as.numeric(sub('.*width="([0-9.]+)".*', "\\1", a))
    out[from:to] <- as.integer(floor(width))
  }
  out
}

# The number of columns of the first block on a sheet: the non-blank cells of
# its heading row.
block_width <- function(path, sheet, label = "Response") {
  sum(!is.na(heading_cells(path, sheet, label)))
}

# Writes `vars` over banner = gen on a gen-fixture design, with nothing
# withheld. `vars` is a character vector; `...` reaches export_crosstab().
write_gen_vars <- function(d, path, vars, ...) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = tidyselect::all_of(vars),
    banner = gen,
    file_name = path,
    min_eff_n = 0,
    ...
  ))
  path
}

# TRUE when the cell's resolved alignment wraps. A cell with no style of its
# own takes style 0, the workbook default.
cell_wraps <- function(wb, sheet, dims) {
  style <- unname(openxlsx2::wb_get_cell_style(wb, sheet, dims))
  style_id <- if (is.na(style) || !nzchar(style)) 0L else as.integer(style)
  xf <- wb$styles_mgr$styles$cellXfs[[style_id + 1L]]
  grepl('wrapText="1"|wrapText="true"', xf)
}

# The stored height of one sheet row, or NA when the row has none of its own.
row_height <- function(wb, sheet, row) {
  attrs <- wb$worksheets[[match(
    sheet,
    wb$get_sheet_names()
  )]]$sheet_data$row_attr
  ht <- attrs$ht[attrs$r == as.character(row)]
  if (length(ht) == 0L || !nzchar(ht)) NA_real_ else as.numeric(ht)
}

# The freeze pane of one sheet, read after wb_load(): the <pane> XML as one
# string, "" when the sheet has no pane.
freeze_pane <- function(path, sheet) {
  wb <- openxlsx2::wb_load(path)
  pane <- wb$worksheets[[match(sheet, wb$get_sheet_names())]]$freezePane
  if (length(pane) == 0L) "" else pane
}

# The stacked call of XB-11 and XB-12: the first block holds the title in
# row 1, the base note in row 2, the spanner in row 3, the heading row in row
# 4 and the two sample-size rows in rows 5 and 6.
write_stacked_pane <- function(d, path, vars, notes) {
  write_gen_vars(
    d,
    path,
    vars,
    layout = "stacked",
    base_notes = notes,
    variance = NULL,
    sample_size_display = "top",
    show_ess = TRUE
  )
}

export_fns <- c("export_crosstab", "export_topline")

# The rows a design tabulates: the phase-2 subset of a twophase design, then
# the in-domain rows when the design carries a domain column.
# test-export-topline.R holds the same helper as in_scope_rows();
# helper-export.R is outside this change.
tabulated_rows <- function(d) {
  keep <- rep(TRUE, nrow(d@data))
  if (S7::S7_inherits(d, surveycore::survey_twophase)) {
    keep <- keep & d@data[[d@variables$subset]]
  }
  if (surveycore::SURVEYCORE_DOMAIN_COL %in% names(d@data)) {
    keep <- keep & d@data[[surveycore::SURVEYCORE_DOMAIN_COL]]
  }
  sum(keep)
}

# Writes the block of one variable with one of the two export functions:
# banner = group, with nothing withheld, for the crosstab. `var` is a
# character scalar.
write_one <- function(fn, d, path, var) {
  fresh_path(path)
  if (fn == "export_crosstab") {
    xt_shared(crosstab_quiet(
      d,
      vars = tidyselect::all_of(var),
      banner = group,
      file_name = path,
      min_eff_n = 0
    ))
  } else {
    xt_shared(topline_quiet(
      d,
      vars = tidyselect::all_of(var),
      file_name = path
    ))
  }
}

# The block that write_one() wrote for `var`: its response labels, and its
# sample sizes. The crosstab gives its two sample-size rows, every column.
# The topline gives the N cell of its Total row, its one unweighted count.
block_summary <- function(fn, path, var) {
  if (fn == "export_crosstab") {
    rows <- sheet_rows(path, var)
    h <- heading_index(rows)
    list(
      responses = as.character(estimate_rows(rows, h, 2L)[[1L]]),
      n = as.integer(rows[[2L]][[h + 1L]]),
      sizes = as.character(unlist(rows[h + 1:2, ]))
    )
  } else {
    rows <- openxlsx2::wb_to_df(
      path,
      sheet = "Topline",
      col_names = FALSE,
      skip_empty_rows = FALSE
    )
    col_a <- as.character(rows[[1L]])
    h <- match("Response", col_a)
    total <- match("Total", col_a)
    list(
      responses = col_a[seq.int(h + 1L, total - 1L)],
      n = as.integer(rows[[3L]][[total]]),
      sizes = as.character(rows[[3L]][[total]])
    )
  }
}

# The two counts of one column of the q1 block: the cells of the unweighted
# and the effective sample-size rows, under the heading row, in column
# `col`, as numbers. Column 2 is the Total column.
ss_cells <- function(path, col = 2L) {
  rows <- sheet_rows(path, "q1")
  h <- heading_index(rows)
  expect_identical(
    as.character(rows[[1L]][h + 1:2]),
    ss_labels,
    label = "the sample-size rows under the heading row"
  )
  list(
    n = as.integer(rows[[col]][[h + 1L]]),
    n_eff = as.numeric(rows[[col]][[h + 2L]])
  )
}

# The full-sample oracle row: n and n_eff from surveycore.
full_counts_oracle <- function(d) {
  suppressWarnings(
    surveycore::get_effective_n(d),
    classes = oracle_classes
  )
}

# The variable label of each fixture column that guard_design() sets. A SATA
# or battery block writes the label in column A.
pct_items <- c(
  q1 = "Question one",
  sata_a = "Option A",
  sata_b = "Option B",
  sata_c = "Option C",
  bat_1 = "Item one",
  bat_2 = "Item two",
  bat_3 = "Item three"
)

# The SATA fixture. sata_a is recoded 1 = Yes, 2 = No, so its chosen value is
# the label of code 1, "Yes". sata_b and sata_c stay unlabelled 0/1, so their
# chosen value is "1".
pct_sata_design <- function(d) {
  d@data$sata_a <- ifelse(d@data$sata_a == 1L, 1, 2)
  d@metadata@value_labels[["sata_a"]] <- c(Yes = 1, No = 2)
  d <- surveycore::set_sata(d, variable = c("sata_a", "sata_b", "sata_c"))
  guard_design(d)
}

pct_sata_chosen <- c(sata_a = "Yes", sata_b = "1", sata_c = "1")

# The get_freqs() rows of one variable, over the whole sample when `banner`
# is NULL, else by `banner`: the column level, the value, pct and n.
pct_oracle <- function(d, var, banner = NULL) {
  ref <- if (is.null(banner)) {
    suppressWarnings(
      surveycore::get_freqs(d, !!rlang::sym(var)),
      classes = oracle_classes
    )
  } else {
    suppressWarnings(
      surveycore::get_freqs(
        d,
        !!rlang::sym(var),
        group = !!rlang::sym(banner)
      ),
      classes = oracle_classes
    )
  }
  data.frame(
    level = if (is.null(banner)) "Full Sample" else as.character(ref[[banner]]),
    value = as.character(ref[[var]]),
    pct = ref$pct,
    n = ref$n,
    stringsAsFactors = FALSE
  )
}

# The expected string of one cell. `col_rows` are the oracle rows of the
# variable in the cell's column; `own` is the row of the cell's category, or
# no row. `-` when nobody in the column answered; `0%` when the column
# answered and the category has no row or n = 0; else the rounded percentage.
expected_pct <- function(col_rows, own, decimals) {
  if (!any(col_rows$n > 0L, na.rm = TRUE)) {
    return("-")
  }
  if (nrow(own) == 0L || own$n[[1L]] == 0L) {
    return("0%")
  }
  paste0(round(own$pct[[1L]] * 100, decimals), "%")
}

# Writes one block of `vars` over banner = group at `decimals`.
write_pct_block <- function(d, path, vars, decimals = 1L) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = tidyselect::all_of(vars),
    banner = group,
    file_name = path,
    min_eff_n = 0,
    decimals = decimals
  ))
}

# The estimate rows of the first block of one sheet, the heading row, and the
# data columns from Total on. Column A is filled down for a battery, whose
# item label sits on the first value row of the item only.
pct_block <- function(path, sheet, label) {
  rows <- sheet_rows(path, sheet)
  h <- heading_index(rows, label)
  heading <- as.character(unlist(rows[h, ]))
  first_col <- match("Full Sample", heading)
  est <- estimate_rows(rows, h, first_col)
  col_a <- as.character(est[[1L]])
  for (i in seq_along(col_a)[-1L]) {
    if (is.na(col_a[[i]])) {
      col_a[[i]] <- col_a[[i - 1L]]
    }
  }
  list(
    est = est,
    col_a = col_a,
    heading = heading,
    data_cols = seq.int(first_col, max(which(!is.na(heading))))
  )
}

# Checks every estimate cell of one block against the oracle, and returns the
# number of cells checked. `kind` is "single", "sata" or "battery".
expect_pct_cells <- function(d, path, vars, kind, decimals, lbl) {
  label <- if (kind == "single") "Response" else "Item"
  blk <- pct_block(path, vars[[1L]], label)
  n_checked <- 0L
  for (var in vars) {
    ref_total <- pct_oracle(d, var)
    ref_group <- pct_oracle(d, var, "group")
    for (r in seq_len(nrow(blk$est))) {
      if (kind != "single" && blk$col_a[[r]] != pct_items[[var]]) {
        next
      }
      value <- switch(
        kind,
        single = blk$col_a[[r]],
        sata = pct_sata_chosen[[var]],
        battery = as.character(blk$est[[2L]][[r]])
      )
      for (j in blk$data_cols) {
        level <- blk$heading[[j]]
        col_rows <- if (level == "Full Sample") {
          ref_total
        } else {
          ref_group[ref_group$level == level, ]
        }
        own <- col_rows[col_rows$value == value, ]
        expect_identical(
          as.character(blk$est[[j]][[r]]),
          expected_pct(col_rows, own, decimals),
          label = paste0(lbl, ": ", var, " = ", value, " in ", level)
        )
        n_checked <- n_checked + 1L
      }
    }
  }
  # Every estimate cell of the block was checked once.
  expect_identical(
    n_checked,
    nrow(blk$est) * length(blk$data_cols),
    label = paste0(lbl, ": cells checked")
  )
  n_checked
}

# The three blocks every cross-design row writes: a single-response block, a
# SATA block with a labelled code-1 item, and a battery block.
pct_blocks <- list(
  single = "q1",
  sata = c("sata_a", "sata_b", "sata_c"),
  battery = c("bat_1", "bat_2", "bat_3")
)

# The XML type of every estimate cell of the first block of one sheet.
# "inlineStr" or "s" is a string; an empty type or "n" is a number.
estimate_cell_types <- function(path, sheet, label) {
  rows <- sheet_rows(path, sheet)
  h <- heading_index(rows, label)
  heading <- as.character(unlist(rows[h, ]))
  first_col <- match("Full Sample", heading)
  last_col <- max(which(!is.na(heading)))
  below <- seq.int(h + 1L, nrow(rows))
  est_rows <- below[
    !as.character(rows[[1L]][below]) %in% ss_labels &
      !is.na(rows[[first_col]][below])
  ]
  wb <- openxlsx2::wb_load(path)
  cc <- wb$worksheets[[match(sheet, wb$sheet_names)]]$sheet_data$cc
  col <- openxlsx2::col2int(cc$c_r)
  keep <- as.integer(cc$row_r) %in%
    est_rows &
    col >= first_col &
    col <= last_col
  list(
    types = cc$c_t[keep],
    n_cells = length(est_rows) * (last_col - first_col + 1L)
  )
}

# The pattern of a rounded percentage, and the four special forms at
# decimals = 1.
pct_pattern <- "^[0-9]+(\\.[0-9]+)?%$"
pct_special <- c("-", "0%", "<0.1%", ">99.9%")

# A 10,000-row taylor design with unit weights, so each estimate is an exact
# share. `Rare` is held by 3 rows, rows 1 to 3; `Agree` by the other 9,997.
# The banner `g` alternates A and B, so column A holds 2 `Rare` rows of 5,000
# and column B holds 1.
rare_design <- function() {
  df <- data.frame(
    rq = c(rep("Rare", 3L), rep("Agree", 9997L)),
    g = rep(c("A", "B"), 5000L),
    wt = 1
  )
  d <- surveycore::as_survey(df, weights = wt)
  surveycore::set_var_label(d, rq = "Rare question", g = "Group")
}

# The rq block of the rare design at `decimals`: the cells of the `Rare` and
# `Agree` rows in the Total, A and B columns, and every cell of the sheet.
rare_cells <- function(d, path, decimals) {
  fresh_path(path)
  xt_shared(export_crosstab(
    d,
    vars = rq,
    banner = g,
    file_name = path,
    min_eff_n = 0,
    decimals = decimals
  ))
  rows <- sheet_rows(path, "rq")
  h <- heading_index(rows)
  heading <- as.character(unlist(rows[h, ]))
  cols <- match(c("Full Sample", "A", "B"), heading)
  col_a <- as.character(rows[[1L]])
  cell_row <- function(value) {
    r <- which(col_a == value)
    stats::setNames(
      vapply(cols, function(j) as.character(rows[[j]][[r]]), character(1L)),
      c("Total", "A", "B")
    )
  }
  list(
    rare = cell_row("Rare"),
    agree = cell_row("Agree"),
    sheet = as.character(unlist(rows))
  )
}

var_en_dash <- intToUtf8(0x2013L)

# The get_freqs() rows of one variable with its variance columns, over the
# whole sample when `banner` is NULL, else by `banner`.
var_oracle <- function(
  d,
  var,
  banner = NULL,
  variance = "se",
  conf_level = 0.95
) {
  ref <- if (is.null(banner)) {
    suppressWarnings(
      surveycore::get_freqs(
        d,
        !!rlang::sym(var),
        variance = variance,
        conf_level = conf_level
      ),
      classes = oracle_classes
    )
  } else {
    suppressWarnings(
      surveycore::get_freqs(
        d,
        !!rlang::sym(var),
        group = !!rlang::sym(banner),
        variance = variance,
        conf_level = conf_level
      ),
      classes = oracle_classes
    )
  }
  out <- data.frame(
    level = if (is.null(banner)) "Full Sample" else as.character(ref[[banner]]),
    value = as.character(ref[[var]]),
    pct = ref$pct,
    n = ref$n,
    stringsAsFactors = FALSE
  )
  if (variance == "se") {
    out$se <- ref$se
  } else {
    out$ci_low <- ref$ci_low
    out$ci_high <- ref$ci_high
  }
  out
}

# The expected variance string of one cell. "" when nobody in the column
# answered, or when the cell's own row is absent or has n = 0.
expected_variance <- function(col_rows, own, variance, decimals = 1L) {
  if (
    !any(col_rows$n > 0L, na.rm = TRUE) ||
      nrow(own) == 0L ||
      own$n[[1L]] == 0L
  ) {
    return("")
  }
  if (variance == "se") {
    return(paste0("(", round(own$se[[1L]] * 100, decimals), "%)"))
  }
  paste0(
    "(",
    round(own$ci_low[[1L]] * 100, decimals),
    "% ",
    var_en_dash,
    " ",
    round(own$ci_high[[1L]] * 100, decimals),
    "%)"
  )
}

# Writes one block of `vars` over banner = group with a variance.
write_var_block <- function(d, path, vars, variance, display = "cell", ...) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = tidyselect::all_of(vars),
    banner = group,
    file_name = path,
    min_eff_n = 0,
    variance = variance,
    variance_display = display,
    ...
  ))
}

# The oracle rows of one cell: `col_rows`, the rows of the cell's column, and
# `own`, the row of the cell's category.
var_cell_oracle <- function(ref_total, ref_group, level, value) {
  col_rows <- if (level == "Full Sample") {
    ref_total
  } else {
    ref_group[ref_group$level == level, ]
  }
  list(col_rows = col_rows, own = col_rows[col_rows$value == value, ])
}

# The response value an estimate row of a block stands for.
var_row_value <- function(kind, var, blk, r) {
  switch(
    kind,
    single = blk$col_a[[r]],
    sata = pct_sata_chosen[[var]],
    battery = as.character(blk$est[[2L]][[r]])
  )
}

# Checks every estimate cell of one block written under
# variance_display = "cell": the estimate, then a line break and the variance
# string when the cell has one. Returns the number of cells that carry a
# variance string.
expect_variance_cells <- function(
  d,
  path,
  vars,
  kind,
  variance,
  lbl,
  conf_level = 0.95
) {
  label <- if (kind == "single") "Response" else "Item"
  blk <- pct_block(path, vars[[1L]], label)
  n_checked <- 0L
  n_variance <- 0L
  for (var in vars) {
    ref_total <- var_oracle(d, var, NULL, variance, conf_level)
    ref_group <- var_oracle(d, var, "group", variance, conf_level)
    for (r in seq_len(nrow(blk$est))) {
      if (kind != "single" && blk$col_a[[r]] != pct_items[[var]]) {
        next
      }
      value <- var_row_value(kind, var, blk, r)
      for (j in blk$data_cols) {
        level <- blk$heading[[j]]
        cell <- var_cell_oracle(ref_total, ref_group, level, value)
        expected <- expected_pct(cell$col_rows, cell$own, 1L)
        v <- expected_variance(cell$col_rows, cell$own, variance)
        if (nzchar(v)) {
          expected <- paste0(expected, "\n", v)
          n_variance <- n_variance + 1L
        }
        expect_identical(
          as.character(blk$est[[j]][[r]]),
          expected,
          label = paste0(lbl, ": ", var, " = ", value, " in ", level)
        )
        n_checked <- n_checked + 1L
      }
    }
  }
  expect_identical(
    n_checked,
    nrow(blk$est) * length(blk$data_cols),
    label = paste0(lbl, ": cells checked")
  )
  n_variance
}

# The rows of the first block of one sheet from its first data row to the
# sheet's last row, the heading row, and the data columns from Total on. The
# sample-size rows sit under the heading row (sample_size_display = "top").
block_body <- function(path, sheet, label) {
  rows <- sheet_rows(path, sheet)
  h <- heading_index(rows, label)
  heading <- as.character(unlist(rows[h, ]))
  first_col <- match("Full Sample", heading)
  first <- h + 1L + length(ss_labels)
  list(
    rows = rows[seq.int(first, nrow(rows)), , drop = FALSE],
    row_nums = seq.int(first, nrow(rows)),
    ss_rows = seq.int(h + 1L, first - 1L),
    heading = heading,
    label_cols = seq_len(first_col - 1L),
    data_cols = seq.int(first_col, max(which(!is.na(heading))))
  )
}

# 300 rows with unit weights. `Rare` is held by rows 1 and 2, so the full
# sample holds 2 of 300. The banner `g` alternates A and B, so each column
# holds one `Rare` row of 150.
neg_bound_design <- function() {
  df <- data.frame(
    rq = c(rep("Rare", 2L), rep("Agree", 298L)),
    g = rep(c("A", "B"), 150L),
    wt = 1
  )
  d <- surveycore::as_survey(df, weights = wt)
  surveycore::set_var_label(d, rq = "Rare question", g = "Group")
}

# The data columns of the first block of a gen-fixture sheet, from its
# heading row: every column right of the label columns.
gen_data_cols <- function(path, sheet, label = "Response") {
  heading <- heading_cells(path, sheet, label)
  seq.int(match("Full Sample", heading), max(which(!is.na(heading))))
}

# The three blocks of the sheet-property rows over the gen fixture: the
# variables, the sheet name and the heading label of each.
var_gen_blocks <- list(
  single = list(vars = "q1", label = "Response"),
  sata = list(vars = c("sata_a", "sata_b", "sata_c"), label = "Item"),
  battery = list(vars = c("bat_1", "bat_2", "bat_3"), label = "Item")
)

# The domain snippet of the test-spec: the design is restricted to group A.
add_domain <- function(d) {
  d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d@data$group == "A"
  d
}

# The banner `gen_na` of the test-spec: 120 Male, 70 Female and 10 missing
# rows, coded 1 and 2. guard_design() labels q1 and group, and `gen_na` gets
# the variable label "Gender", so no missing-label warning fires.
add_gen_na_fixture <- function(d) {
  d <- guard_design(d)
  d@data$gen_na <- c(rep(1, 120), rep(2, 70), rep(NA, 10))
  d <- surveycore::set_val_labels(d, gen_na = c(Male = 1, Female = 2))
  surveycore::set_var_label(d, gen_na = "Gender")
}

# q1 with a missing value on every 20th row, so every design, twophase
# included, tabulates some missing rows.
add_q1_missing <- function(d) {
  d@data$q1[seq(5L, nrow(d@data), by = 20L)] <- NA_character_
  d
}

# The get_freqs() rows of q1 at na.rm, over the whole sample when `banner` is
# NULL, else by `banner`. A missing level reads `na_label`, the vocabulary of
# the sheet.
na_oracle <- function(d, banner = NULL, na_label = "No answer") {
  ref <- if (is.null(banner)) {
    suppressWarnings(
      surveycore::get_freqs(d, q1, na.rm = FALSE),
      classes = oracle_classes
    )
  } else {
    suppressWarnings(
      surveycore::get_freqs(
        d,
        q1,
        group = !!rlang::sym(banner),
        na.rm = FALSE
      ),
      classes = oracle_classes
    )
  }
  level <- if (is.null(banner)) {
    rep(NA_character_, nrow(ref))
  } else {
    as.character(ref[[banner]])
  }
  value <- as.character(ref$q1)
  data.frame(
    level = ifelse(is.na(level), na_label, level),
    value = ifelse(is.na(value), na_label, value),
    pct = ref$pct,
    n = ref$n,
    stringsAsFactors = FALSE
  )
}

# Column A of one sheet from row 1 through its last written row, with a blank
# cell read as "". An unwritten cell reads back as NA and a written empty
# string can read back as "", so the two are made one.
col_a_text <- function(path, sheet) {
  col_a <- sheet_col_a(path, sheet)
  col_a[is.na(col_a)] <- ""
  col_a[seq_len(max(which(nzchar(col_a))))]
}

# The XR-01 and XR-02 call: one block on its own sheet, with a base note, the
# standard-error legend, both sample-size rows and the withheld lines under
# the table. The floor of 50 withholds Female and keeps Male on every design.
write_row_order <- function(d, path, display) {
  fresh_path(path)
  suppressWarnings(
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = path,
      base_notes = c(q1 = "Base: all adults"),
      variance = "se",
      show_ess = TRUE,
      withheld_note = "every",
      min_eff_n = 50,
      layout = "per_question",
      sample_size_display = display
    )),
    classes = "surveyreports_warning_subgroup_withheld"
  )
}

# The estimate rows of the q1 block and its heading row, from a written file.
q1_block <- function(path) {
  rows <- sheet_rows(path, "q1")
  h <- heading_index(rows)
  list(
    heading = as.character(unlist(rows[h, ])),
    est = estimate_rows(rows, h, 2L)
  )
}

# Checks the cells of one heading's column against get_freqs() rows, built
# into strings with round() and paste0(). Returns the number of cells.
expect_column_matches <- function(blk, heading, ref_rows, lbl) {
  j <- match(heading, blk$heading)
  expect_false(is.na(j), label = paste0(lbl, ": the column is written"))
  for (r in seq_len(nrow(blk$est))) {
    value <- as.character(blk$est[[1L]][[r]])
    own <- ref_rows[as.character(ref_rows$q1) == value, ]
    expect_identical(nrow(own), 1L, label = paste0(lbl, ": ", value, " row"))
    expect_gt(own$n, 0L)
    expect_identical(
      as.character(blk$est[[j]][[r]]),
      paste0(round(own$pct * 100, 1), "%"),
      label = paste0(lbl, ": ", value)
    )
  }
  nrow(blk$est)
}

# The collision fixture: `gen` holds the labelled codes 1 and 2, the
# unlabelled code 3 and missing values. Under na.rm = FALSE the code and the
# missing values would both key as NA (spec 3.7, decision 2026-11-30).
add_unlabelled_with_missing <- function(d) {
  d <- add_gen_fixture(d)
  d@data$gen <- rep(c(1, 1, 1, 1, 1, 1, 2, 2, 3, NA), length.out = 200L)
  suppressWarnings(
    surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2)),
    classes = "surveycore_warning_missing_labels"
  )
}

# The single, SATA and battery call of the test-spec.
hy_mixed <- c("q1", "sata_a", "sata_b", "sata_c", "bat_1", "bat_2", "bat_3")

# The style of each element of spec 3.21.3, as the fields a test compares.
hy_title <- list(
  font = "Calibri",
  size = 12,
  bold = TRUE,
  italic = FALSE,
  colour = "FFFFFFFF",
  fill = hs_navy,
  h = "left",
  v = "center",
  indent = 1L,
  wrap = TRUE
)
hy_note <- list(
  font = "Calibri",
  size = 10,
  bold = FALSE,
  italic = TRUE,
  colour = "FF404040",
  fill = "none",
  h = "left",
  v = "center",
  wrap = TRUE
)
hy_spanner <- list(
  font = "Calibri",
  size = 11,
  bold = TRUE,
  italic = FALSE,
  colour = hs_navy,
  fill = "FFC8D4E6",
  h = "center",
  v = "center",
  wrap = TRUE
)
hy_heading <- list(
  font = "Calibri",
  size = 11,
  bold = TRUE,
  italic = FALSE,
  colour = hs_navy,
  fill = "FFDDE5F0",
  v = "center",
  wrap = TRUE,
  bottom = hs_rule_heading
)
hy_ss <- list(
  font = "Calibri",
  size = 10,
  bold = FALSE,
  italic = TRUE,
  colour = "FF404040",
  fill = "none",
  v = "center",
  wrap = FALSE
)
hy_label <- list(
  font = "Calibri",
  size = 11,
  bold = FALSE,
  italic = FALSE,
  colour = "FF000000",
  h = "left",
  v = "center",
  wrap = TRUE
)
hy_estimate <- list(
  font = "Calibri",
  size = 11,
  bold = FALSE,
  italic = FALSE,
  colour = "FF000000",
  h = "right",
  v = "center",
  wrap = TRUE
)
hy_variance <- list(
  font = "Calibri",
  size = 9,
  bold = FALSE,
  italic = FALSE,
  colour = "FF595959",
  h = "right",
  v = "center",
  wrap = TRUE
)

# Writes `vars` over `banner` on `d` and returns the saved workbook, loaded.
# `vars` and `banner` are character vectors; `...` reaches export_crosstab().
hy_write <- function(d, path, vars, banner = "gen", min_eff_n = 0, ...) {
  fresh_path(path)
  xt_shared(crosstab_quiet(
    d,
    vars = tidyselect::all_of(vars),
    banner = tidyselect::all_of(banner),
    file_name = path,
    min_eff_n = min_eff_n,
    ...
  ))
  openxlsx2::wb_load(path)
}

# The sheet rows whose column A holds one of `labels`, in sheet order.
hy_rows_of <- function(path, sheet, labels) {
  which(sheet_col_a(path, sheet) %in% labels)
}

# The q1 response labels of a design, so a test finds the response rows by
# their text.
hy_q1_values <- function(d) {
  unique(as.character(d@data$q1))
}

# The XY-12 call: gen at the floor of 50, so Female is withheld and one
# withheld line is written under the block.
hy_write_withheld <- function(d, path, ...) {
  suppressWarnings(
    hy_write(
      d,
      path,
      "q1",
      min_eff_n = gen_floor,
      withheld_note = "every",
      ...
    ),
    classes = "surveyreports_warning_subgroup_withheld"
  )
}

# A variable label of about 150 characters, and one of about 60.
hy_long_label <- paste(rep("How strongly do you agree", 6L), collapse = " ")
hy_gen_label <- "Gender of the respondent as recorded at the time of the survey"

# The XY-22 call: all six dataset keys, and the floor of 50, so Female is
# withheld and all three blocks of the About sheet are written.
hy_write_about <- function(d, path) {
  d <- surveycore::set_dataset_metadata(
    add_gen_fixture(d),
    survey_name = "Test Survey",
    data_name = "Test Data v2",
    vendor = "Test Vendor",
    field_start = "2024-03-01",
    field_end = "2024-03-31",
    field_period = "Spring 2024"
  )
  suppressWarnings(
    hy_write(d, path, hy_mixed, min_eff_n = gen_floor),
    classes = "surveyreports_warning_subgroup_withheld"
  )
}


# -- Shared workbooks -----------------------------------------------------------
# Many blocks write the same workbook from the same inputs: the same design,
# the same arguments. xt_shared() writes a workbook once per test process and
# gives a copy of the saved file to each later call with the same inputs.
#
# Each distinct call runs the export function once, so every code path a
# call reaches still runs. A later block with the same call takes a copy.
#
# A copy also signals again each warning and message that the first call
# raised, in the same order, with the same class. An expect_warning() or an
# expect_no_warning() around a call sees what the call itself raises.
#
# The key of a call is its expression, the value of each variable the
# expression names outside `file_name` (the design, the variable list, the
# arguments in `...`), and the options that change which warnings a call
# raises. A call whose value is not its file path is not shared.
xt_store <- new.env(parent = emptyenv())

xt_key <- function(expr, env) {
  rest <- expr
  rest$file_name <- NULL
  vars <- all.vars(rest)
  dots <- if ("..." %in% vars) eval(quote(list(...)), env) else NULL
  vars <- setdiff(vars, "...")
  vals <- lapply(vars, function(v) {
    if (!exists(v, envir = env)) {
      return(NULL)
    }
    val <- get(v, envir = env)
    if (is.function(val)) deparse(val) else val
  })
  opts <- options()
  opts <- opts[grepl(
    "^(lifecycle|surveyreports|surveycore|tidyselect|rlang|warn$|OutDec$)",
    names(opts)
  )]
  opts <- opts[order(names(opts))]
  # The path itself is not in the key, but what a check of the path can see
  # is: its extension, and whether its folder exists.
  path <- eval(expr$file_name, env)
  path_facts <- if (is.character(path) && length(path) == 1L) {
    list(tolower(tools::file_ext(path)), dir.exists(dirname(path)))
  } else {
    list(path)
  }
  rlang::hash(list(
    deparse(expr),
    stats::setNames(vals, vars),
    dots,
    opts,
    path_facts
  ))
}

xt_shared <- function(call) {
  expr <- substitute(call)
  env <- parent.frame()
  file_name <- eval(expr$file_name, env)
  key <- xt_key(expr, env)
  hit <- xt_store[[key]]

  if (is.null(hit)) {
    conds <- list()
    value <- withCallingHandlers(
      eval(expr, env),
      warning = function(w) conds[[length(conds) + 1L]] <<- w,
      message = function(m) conds[[length(conds) + 1L]] <<- m
    )
    stored <- tempfile("xt-shared-", fileext = ".xlsx")
    file.copy(file_name, stored)
    # A call whose value is not its file path is not shared: a copy could
    # not give back the right value.
    if (identical(value, file_name)) {
      xt_store[[key]] <- list(file = stored, conds = conds)
    }
    return(invisible(value))
  }

  if (!isTRUE(file.copy(hit$file, file_name, overwrite = TRUE))) {
    # nocov start
    # Defensive: the key holds the path's folder state, so a copy that
    # fails is not expected. Run the call itself.
    return(eval(expr, env))
    # nocov end
  }
  for (cnd in hit$conds) {
    if (inherits(cnd, "warning")) warning(cnd) else message(cnd)
  }
  invisible(file_name)
}
