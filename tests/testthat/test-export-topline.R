# tests/testthat/test-export-topline.R

# 1. Happy paths ------------------------------------------------------------------

# The table-shape test of .claude/rules/testing.md, Cross-design testing. The
# layout, style and text blocks of the "Topline" sheet run on taylor alone.
# They are safe only while every design writes a table of the same shape as
# taylor's: the same sheets, the same number of rows and columns, and the same
# labels in column A. The numbers in the cells may differ.
test_that("export_topline() writes a table of the same shape on every design", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  vars <- c("q1", "sata_a", "sata_b", "sata_c", "bat_1", "bat_2", "bat_3")

  shapes <- lapply(designs, function(d) {
    fresh_path(out)
    topline_quiet(
      cover_design(d),
      vars = tidyselect::all_of(vars),
      file_name = out
    )
    sheets <- openxlsx2::wb_load(out)$get_sheet_names()
    lapply(stats::setNames(sheets, sheets), function(sheet) {
      rows <- sheet_rows(out, sheet)
      list(dim = dim(rows), col_a = as.character(rows[[1L]]))
    })
  })
  for (nm in setdiff(names(shapes), "taylor")) {
    expect_identical(
      shapes[[nm]],
      shapes$taylor,
      label = paste0(nm, ": the table shape")
    )
  }
})

test_that("make_all_designs() returns one design per survey_base subclass", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)

  expect_identical(
    names(designs),
    c("taylor", "replicate", "twophase", "nonprob")
  )
  expect_true(S7::S7_inherits(designs$nonprob, surveycore::survey_nonprob))
})

test_that("export_topline() creates a non-empty .xlsx file for all 4 design types", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    result <- withVisible(topline_quiet(
      cover_design(designs[[nm]]),
      vars = q1,
      file_name = out
    ))

    expect_false(result$visible, label = paste0(nm, ": return invisible"))
    expect_identical(
      result$value,
      out,
      label = paste0(nm, ": return file_name")
    )
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    expect_gt(file.info(out)$size, 0L, label = paste0(nm, ": file non-empty"))

    wb <- openxlsx2::wb_load(out)
    expect_true(
      "Topline" %in% wb$sheet_names,
      label = paste0(nm, ": Topline sheet")
    )
  }
})

# .save_workbook() takes one of two routes: zip::zip() when the zip package
# is installed, and the openxlsx2 default when it is not. The design type
# cannot change the route, so these blocks run on taylor alone.
test_that("export_topline() writes a readable file when zip::zip() saves it", {
  skip_if_not_installed("surveycore")
  skip_if_not_installed("zip")
  testthat::local_mocked_bindings(.zip_available = function() TRUE)
  withr::local_options(
    openxlsx2.no_utils_zip = "before",
    openxlsx2.no_bsdtar = "before"
  )
  d <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(d)) {
    result <- topline_quiet(cover_design(d[[nm]]), vars = q1, file_name = out)

    expect_identical(result, out, label = paste0(nm, ": return file_name"))
    wb <- openxlsx2::wb_load(out)
    expect_true("Topline" %in% wb$sheet_names, label = paste0(nm, ": sheet"))
    expect_identical(getOption("openxlsx2.no_utils_zip"), "before")
    expect_identical(getOption("openxlsx2.no_bsdtar"), "before")
  }
})

test_that("export_topline() writes a readable file when zip is not installed", {
  skip_if_not_installed("surveycore")
  testthat::local_mocked_bindings(.zip_available = function() FALSE)
  withr::local_options(
    openxlsx2.no_utils_zip = "before",
    openxlsx2.no_bsdtar = "before"
  )
  d <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(d)) {
    result <- topline_quiet(cover_design(d[[nm]]), vars = q1, file_name = out)

    expect_identical(result, out, label = paste0(nm, ": return file_name"))
    wb <- openxlsx2::wb_load(out)
    expect_true("Topline" %in% wb$sheet_names, label = paste0(nm, ": sheet"))
    expect_identical(getOption("openxlsx2.no_utils_zip"), "before")
    expect_identical(getOption("openxlsx2.no_bsdtar"), "before")
  }
})

# No public call reaches .write_cells() with an empty grid, so this block
# calls it directly.
test_that(".write_cells() writes nothing for a grid with no rows or columns", {
  wb <- openxlsx2::wb_workbook()$add_worksheet(sheet = "S")
  before <- wb$worksheets[[1L]]$sheet_data$cc

  for (x in list(data.frame(a = character(0)), data.frame())) {
    result <- surveyreports:::.write_cells(wb, "S", x, start_row = 1L)

    expect_true(inherits(result, "wbWorkbook"))
    expect_identical(result$worksheets[[1L]]$sheet_data$cc, before)
  }
})

# 2. Multiple variables -----------------------------------------------------------

test_that("export_topline() includes all variable names in the workbook for multiple vars", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  # question_text falls back to variable name when no label is set;
  # the label warning fires — suppress it here since we're testing workbook content
  suppressWarnings(
    export_topline(d, vars = c(q1, q2), file_name = out),
    classes = "surveyreports_warning_missing_variable_label"
  )

  wb <- openxlsx2::wb_load(out)
  expect_true("Topline" %in% wb$sheet_names)

  cells <- unlist(openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE))
  cells <- as.character(cells[!is.na(cells)])

  expect_true(
    any(grepl("q1|Agree|Neutral|Disagree", cells)),
    label = "q1 content in workbook"
  )
  expect_true(any(grepl("q2|Yes|No", cells)), label = "q2 content in workbook")
})

# 3. survey_collection wave columns -----------------------------------------------

test_that("export_topline() handles survey_collection with wave columns", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)

  coll <- surveycore::as_survey_collection(
    wave1 = cover_design(designs$taylor),
    wave2 = cover_design(designs$replicate)
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(export_topline(coll, vars = q1, file_name = out))
  expect_true(file.exists(out))

  wb <- openxlsx2::wb_load(out)
  expect_true("Topline" %in% wb$sheet_names)

  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_true(any(grepl("Total", cells)), label = "Total column present")
  expect_true(any(grepl("wave1", cells)), label = "wave1 in headers")
  expect_true(any(grepl("wave2", cells)), label = "wave2 in headers")
  expect_true(any(grepl("n=", cells)), label = "(n=) in wave headers")
})

# 4. var_type dispatch: SATA and battery ------------------------------------------

test_that("export_topline() handles SATA variables for all design types", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    expect_no_error(
      topline_quiet(
        designs[[nm]],
        vars = c(sata_a, sata_b, sata_c),
        file_name = out
      )
    )
    expect_true(file.exists(out))
  }
})

test_that("export_topline() handles battery variables for all design types", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    expect_no_error(
      topline_quiet(
        designs[[nm]],
        vars = c(bat_1, bat_2, bat_3),
        file_name = out
      )
    )
    expect_true(file.exists(out))
  }
})

test_that("export_topline() heads a SATA block with the shared question preface", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    # Labelled items: variable_label holds the item text, preface the question
    d <- surveycore::set_var_label(
      designs[[nm]],
      variable = c("sata_a", "sata_b", "sata_c"),
      label = c("Option A", "Option B", "Option C")
    )
    unlink(out)
    topline_quiet(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

    wb <- openxlsx2::wb_load(out)
    df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)

    expect_identical(
      as.character(df[1L, 1L]),
      "Which of the following apply to you?",
      label = paste0(nm, ": SATA header cell is the question preface")
    )
    expect_true(
      all(c("Option A", "Option B", "Option C") %in% as.character(df[[1L]])),
      label = paste0(nm, ": item labels remain the row labels")
    )
  }
})

test_that("export_topline() heads a battery block with the shared question preface", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- surveycore::set_var_label(
      designs[[nm]],
      variable = c("bat_1", "bat_2", "bat_3"),
      label = c("Item one", "Item two", "Item three")
    )
    unlink(out)
    topline_quiet(d, vars = c(bat_1, bat_2, bat_3), file_name = out)

    wb <- openxlsx2::wb_load(out)
    df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)

    expect_identical(
      as.character(df[1L, 1L]),
      "Please rate the following items:",
      label = paste0(nm, ": battery header cell is the question preface")
    )
    expect_true(
      all(c("Item one", "Item two", "Item three") %in% as.character(df[[1L]])),
      label = paste0(nm, ": item labels remain the sub-item headers")
    )
  }
})

test_that("export_topline() heads a single block with variable_label even when a preface is set", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = "q1",
    label = "Agreement question"
  )
  d <- surveycore::set_question_preface(
    d,
    variable = "q1",
    preface = "Intro text"
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(d, vars = q1, file_name = out)

  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)

  expect_identical(as.character(df[1L, 1L]), "Agreement question")
})

test_that(".group_header_text() falls back to question_text when no preface exists", {
  frame_na <- tibble::tibble(
    question_text = "First item label",
    question_preface = NA_character_
  )
  frame_empty <- tibble::tibble(
    question_text = "First item label",
    question_preface = ""
  )

  expect_identical(
    surveyreports:::.group_header_text(frame_na),
    "First item label"
  )
  expect_identical(
    surveyreports:::.group_header_text(frame_empty),
    "First item label"
  )
})

# 5. Variance options -------------------------------------------------------------

test_that("export_topline() variance = NULL produces no se/ci columns in frame", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(export_topline(
    d,
    vars = q1,
    file_name = out,
    variance = NULL
  ))
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_false(
    any(grepl("(?i)\\bse\\b|std.*err", cells, perl = TRUE)),
    label = "no se column when variance=NULL"
  )
  expect_false(
    any(grepl("(?i)ci_|conf.*int|lower|upper", cells, perl = TRUE)),
    label = "no ci column when variance=NULL"
  )
})

test_that("export_topline() variance = 'se' produces no error", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(
    suppressWarnings(export_topline(
      d,
      vars = q1,
      file_name = out,
      variance = "se"
    ))
  )
  expect_true(file.exists(out))
})

test_that("export_topline() variance = 'ci' produces no error", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(
    suppressWarnings(export_topline(
      d,
      vars = q1,
      file_name = out,
      variance = "ci"
    ))
  )
  expect_true(file.exists(out))
})

# 6. show_n and show_eff_n --------------------------------------------------------

test_that("export_topline() show_n = FALSE omits N from workbook", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(export_topline(
    d,
    vars = q1,
    file_name = out,
    show_n = FALSE
  ))
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)

  # With show_n = FALSE the third column should be empty / absent
  expect_true(ncol(df) <= 2L || all(is.na(df[[3]])))
})

test_that("export_topline() show_n = TRUE includes N column", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(export_topline(d, vars = q1, file_name = out, show_n = TRUE))
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_true(any(grepl("^N$", cells)), label = "N header present")
})

test_that("export_topline() show_eff_n = TRUE adds eff N to % header", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(
    export_topline(d, vars = q1, file_name = out, show_eff_n = TRUE)
  )
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_true(any(grepl("Eff N", cells)), label = "Eff N in header")
})

# 7. Missing metadata warning -----------------------------------------------------

test_that("export_topline() warns about missing variable_label when unset", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_warning(
    export_topline(d, vars = q1, file_name = out),
    class = "surveyreports_warning_missing_variable_label"
  )
})

test_that("export_topline() does not warn when variable_label is set", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = "q1",
    label = "Agreement question"
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_warning(export_topline(d, vars = q1, file_name = out))
})

test_that("export_topline() uses variable name as question text when label unset", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(export_topline(d, vars = q1, file_name = out))
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_true(
    any(grepl("^q1$", cells)),
    label = "var name used as question text"
  )
})

# 9. Edge cases -------------------------------------------------------------------

test_that("export_topline() handles a single-value variable", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d@data$sv <- "constant"
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(
    suppressWarnings(export_topline(d, vars = sv, file_name = out))
  )
  expect_true(file.exists(out))
})

test_that("export_topline() handles a minimal two-row design", {
  skip_if_not_installed("surveycore")
  # surveycore requires >= 2 rows; 2-row is the minimal viable design
  df2 <- data.frame(q1 = c("Agree", "Disagree"), wt = c(1.0, 1.5))
  d2 <- surveycore::as_survey(df2, weights = wt)
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(
    suppressWarnings(export_topline(d2, vars = q1, file_name = out))
  )
  expect_true(file.exists(out))
})

test_that("export_topline() collection with show_eff_n = TRUE writes the wave headers", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  coll <- surveycore::as_survey_collection(
    wave1 = designs$taylor,
    wave2 = designs$replicate
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  suppressWarnings(
    export_topline(coll, vars = q1, file_name = out, show_eff_n = TRUE)
  )
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])

  expect_true(file.exists(out))
  # The wave headers are always written. No header carries an effective N
  # on a collection; TN-03 asserts the exact text.
  expect_true(any(grepl("wave1|wave2|Total", cells)))
})

test_that("export_topline() handles survey_collection where one wave is missing the variable", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)

  # wave2 design without q1 — validation passes (uses wave1), wave2 gets (n/a) placeholder
  df_no_q1 <- make_survey_data(seed = 42)
  df_no_q1 <- df_no_q1[, !names(df_no_q1) %in% "q1"]
  wave2_no_q1 <- surveycore::as_survey(
    df_no_q1,
    ids = psu,
    strata = strata,
    weights = wt,
    nest = TRUE
  )
  coll <- surveycore::as_survey_collection(
    wave1 = designs$taylor,
    wave2 = wave2_no_q1
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_error(
    suppressWarnings(export_topline(coll, vars = q1, file_name = out))
  )
  expect_true(file.exists(out))
  wb <- openxlsx2::wb_load(out)
  df <- openxlsx2::wb_to_df(wb, sheet = "Topline", col_names = FALSE)
  cells <- as.character(unlist(df)[!is.na(unlist(df))])
  expect_true(any(grepl("wave1", cells)))
  expect_true(any(grepl("wave2", cells)))
})

# 10. Numerical accuracy ----------------------------------------------------------

test_that(".build_freq_frame() totals match surveycore::get_freqs() for q1 [numerical]", {
  skip_if_not_installed("surveycore")
  d <- cover_design(make_all_designs(seed = 42)$taylor)
  clf <- surveycore::classify_question_type(d, "q1")

  frame <- surveyreports:::.build_freq_frame(
    d,
    "q1",
    clf,
    conf_level = 0.95,
    show_eff_n = FALSE
  )$frame
  total_rows <- frame[frame$subgroup_type == "total", ]

  ref <- suppressWarnings(surveycore::get_freqs(d, q1))

  for (val in ref[[1L]]) {
    rr_pct <- total_rows$pct[total_rows$value == as.character(val)]
    sc_pct <- ref$pct[ref[[1L]] == val]
    expect_equal(
      rr_pct,
      sc_pct,
      tolerance = 1e-10,
      label = paste0("pct match for value '", val, "'")
    )
  }
})

test_that(".build_freq_frame() SE matches surveycore::get_freqs() with variance='se'", {
  skip_if_not_installed("surveycore")
  d <- cover_design(make_all_designs(seed = 42)$taylor)
  clf <- surveycore::classify_question_type(d, "q1")

  frame <- surveyreports:::.build_freq_frame(
    d,
    "q1",
    clf,
    variance = "se",
    conf_level = 0.95
  )$frame
  total_rows <- frame[frame$subgroup_type == "total", ]

  ref <- suppressWarnings(surveycore::get_freqs(d, q1, variance = "se"))

  for (val in ref[[1L]]) {
    rr_se <- total_rows$se[total_rows$value == as.character(val)]
    sc_se <- ref$se[ref[[1L]] == val]
    expect_equal(
      rr_se,
      sc_se,
      tolerance = 1e-8,
      label = paste0("se match for value '", val, "'")
    )
  }
})

test_that(".build_freq_frame() CI bounds match surveycore::get_freqs() with variance='ci'", {
  skip_if_not_installed("surveycore")
  d <- cover_design(make_all_designs(seed = 42)$taylor)
  clf <- surveycore::classify_question_type(d, "q1")

  frame <- surveyreports:::.build_freq_frame(
    d,
    "q1",
    clf,
    variance = "ci",
    conf_level = 0.95
  )$frame
  total_rows <- frame[frame$subgroup_type == "total", ]

  ref <- suppressWarnings(surveycore::get_freqs(
    d,
    q1,
    variance = "ci",
    conf_level = 0.95
  ))

  for (val in ref[[1L]]) {
    rr_low <- total_rows$ci_low[total_rows$value == as.character(val)]
    rr_high <- total_rows$ci_high[total_rows$value == as.character(val)]
    sc_low <- ref$ci_low[ref[[1L]] == val]
    sc_high <- ref$ci_high[ref[[1L]] == val]
    expect_equal(
      rr_low,
      sc_low,
      tolerance = 1e-6,
      label = paste0("ci_low match for value '", val, "'")
    )
    expect_equal(
      rr_high,
      sc_high,
      tolerance = 1e-6,
      label = paste0("ci_high match for value '", val, "'")
    )
  }
})

# 8. Error paths -------------------------------------------------------------------

test_that("export_topline() errors when design is not a survey object", {
  out <- withr::local_tempfile(fileext = ".xlsx")
  df <- data.frame(q1 = 1:5, wt = rep(1, 5))

  expect_error(
    export_topline(df, vars = q1, file_name = out),
    class = "surveyreports_error_not_survey_object"
  )
  expect_snapshot(error = TRUE, export_topline(df, vars = q1, file_name = out))
})

test_that("export_topline() errors when vars resolves to zero columns", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(d, vars = starts_with("zzz"), file_name = out),
    class = "surveyreports_error_vars_empty_selection"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = starts_with("zzz"), file_name = out)
  )
})

test_that("export_topline() errors when vars_resolved contains a missing column", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    surveyreports:::.validate_export_inputs(
      d,
      "nonexistent_col",
      out,
      0.95,
      1L
    ),
    class = "surveyreports_error_var_not_found"
  )
  expect_snapshot(
    error = TRUE,
    surveyreports:::.validate_export_inputs(d, "nonexistent_col", out, 0.95, 1L)
  )
})

test_that("export_topline() errors when file_name does not end in .xlsx", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor

  expect_error(
    export_topline(d, vars = q1, file_name = "output.csv"),
    class = "surveyreports_error_invalid_file_name"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = q1, file_name = "output.csv")
  )
})

test_that("export_topline() errors when conf_level is outside (0, 1)", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(d, vars = q1, file_name = out, conf_level = 1.5),
    class = "surveyreports_error_invalid_conf_level"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = q1, file_name = out, conf_level = 1.5)
  )
})

test_that("export_topline() errors when decimals is negative", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(d, vars = q1, file_name = out, decimals = -1),
    class = "surveyreports_error_invalid_decimals"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = q1, file_name = out, decimals = -1)
  )
})

# The class alone: the block above snapshots its message.
test_that("export_topline() errors when decimals is not a whole number", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(d, vars = q1, file_name = out, decimals = 1.5),
    class = "surveyreports_error_invalid_decimals"
  )
})

# 11. base_notes ------------------------------------------------------------------

test_that("export_topline() writes an italic base row under the title and shifts the table", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = "q1",
    label = "Agreement question"
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(
    d,
    vars = q1,
    file_name = out,
    base_notes = c(q1 = "Base: All respondents (n=200)")
  )

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  expect_identical(as.character(df[1L, 1L]), "Agreement question")
  expect_identical(as.character(df[2L, 1L]), "Base: All respondents (n=200)")
  # Header shifted from row 2 to row 3
  expect_identical(as.character(df[3L, 1L]), "Response")
})

test_that("export_topline() writes no base row when base_notes is NULL", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = "q1",
    label = "Agreement question"
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(d, vars = q1, file_name = out)

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  expect_identical(as.character(df[2L, 1L]), "Response")
  expect_false(any(grepl("^Base:", as.character(df[[1L]])), na.rm = TRUE))
})

test_that("export_topline() keys battery sub-item base notes by their own variable names", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = c("bat_1", "bat_2", "bat_3"),
    label = c("Item one", "Item two", "Item three")
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(
    d,
    vars = c(bat_1, bat_2, bat_3),
    file_name = out,
    base_notes = c(
      bat_1 = "Base: item-one note",
      bat_3 = "Base: item-three note"
    )
  )

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  col_a <- as.character(df[[1L]])

  row_1 <- which(col_a == "Item one")[[1L]]
  row_2 <- which(col_a == "Item two")[[1L]]
  row_3 <- which(col_a == "Item three")[[1L]]
  expect_identical(col_a[[row_1 + 1L]], "Base: item-one note")
  expect_identical(
    col_a[[row_2 + 1L]],
    "Response",
    label = "sub-item without an entry gets no base row"
  )
  expect_identical(col_a[[row_3 + 1L]], "Base: item-three note")
})

test_that("export_topline() keys a SATA group's base note by its first member", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d <- surveycore::set_var_label(
    d,
    variable = c("sata_a", "sata_b", "sata_c"),
    label = c("Option A", "Option B", "Option C")
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(
    d,
    vars = c(sata_a, sata_b, sata_c),
    file_name = out,
    base_notes = c(sata_a = "Base: sata group note")
  )

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  expect_identical(as.character(df[2L, 1L]), "Base: sata group note")
  expect_identical(as.character(df[3L, 1L]), "Item")
})

test_that("export_topline() errors when base_notes is not fully named", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(
      d,
      vars = q1,
      file_name = out,
      base_notes = c("unnamed note")
    ),
    class = "surveyreports_error_base_notes_invalid"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(
      d,
      vars = q1,
      file_name = out,
      base_notes = c("unnamed note")
    )
  )
})

test_that("export_topline() errors when base_notes is not a character vector", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_topline(d, vars = q1, file_name = out, base_notes = 1L:3L),
    class = "surveyreports_error_base_notes_invalid"
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = q1, file_name = out, base_notes = 1L:3L)
  )
})

# 12. True-zero SATA cells --------------------------------------------------------

test_that("export_topline() prints 0 for an asked-but-never-selected SATA option", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  d@data$sata_b <- 0L
  d <- surveycore::set_var_label(
    d,
    variable = c("sata_a", "sata_b", "sata_c"),
    label = c("Option A", "Option B", "Option C")
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  row_b <- which(as.character(df[[1L]]) == "Option B")[[1L]]
  expect_identical(as.numeric(df[row_b, 2L]), 0)
  expect_identical(as.numeric(df[row_b, 3L]), 0)
})

test_that("export_topline() leaves a never-asked SATA item blank, not 0", {
  skip_if_not_installed("surveycore")
  d <- make_all_designs(seed = 42)$taylor
  # sata_b: never asked at all (all NA) -- must stay blank
  d@data$sata_b <- NA_integer_
  d <- surveycore::set_var_label(
    d,
    variable = c("sata_a", "sata_b", "sata_c"),
    label = c("Option A", "Option B", "Option C")
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The all-NA sata_b is dropped with a warning. That warning is the setup of
  # this test, not its subject.
  suppressWarnings(
    export_topline(d, vars = c(sata_a, sata_b, sata_c), file_name = out),
    classes = "surveyreports_warning_all_na_dropped"
  )

  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  col_a <- as.character(df[[1L]])
  row_b <- which(col_a == "Option B")
  if (length(row_b) > 0L) {
    expect_true(
      is.na(df[row_b[[1L]], 2L]),
      label = "never-asked item pct is blank"
    )
  } else {
    # get_freqs() may drop an all-NA item from the frame entirely --
    # absence (no 0-valued row) also satisfies the contract
    expect_true(TRUE)
  }
})

# The "chosen" value of a SATA item is code 1, read before value labels are
# applied. The blocks below recode sata_a in the test body. `codes` holds the
# new codes for the fixture's 0 and 1; `labels` is the item's value labels.
# The three items get variable labels, so each row is found by its label.
recode_sata_a <- function(d, codes, labels = NULL) {
  d@data$sata_a <- ifelse(d@data$sata_a == 1L, codes[[2L]], codes[[1L]])
  d@metadata@value_labels[["sata_a"]] <- labels
  d <- surveycore::set_sata(d, variable = c("sata_a", "sata_b", "sata_c"))
  surveycore::set_var_label(
    d,
    variable = c("sata_a", "sata_b", "sata_c"),
    label = c("Option A", "Option B", "Option C")
  )
}

# The row of the Topline sheet whose first cell is `label`.
topline_row <- function(df, label) {
  which(as.character(df[[1L]]) == label)
}

test_that("export_topline() prints the code-1 share for a labelled SATA item", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    d <- recode_sata_a(designs[[nm]], c(2, 1), c(Yes = 1, No = 2))

    topline_quiet(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
    row_a <- topline_row(df, "Option A")
    expect_identical(length(row_a), 1L, label = paste0(nm, ": item row"))

    ref <- quiet_nonprob(surveycore::get_freqs(d, sata_a))
    ref_pct <- ref$pct[as.character(ref[[1L]]) == "Yes"]
    expect_equal(
      as.numeric(df[row_a, 2L]),
      round(100 * ref_pct, 1L),
      tolerance = 1e-10,
      label = paste0(nm, ": % cell")
    )
  }
})

test_that("export_topline() prints the code-1 N for a labelled SATA item", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    d <- recode_sata_a(designs[[nm]], c(2, 1), c(Yes = 1, No = 2))

    topline_quiet(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
    row_a <- topline_row(df, "Option A")
    expect_identical(length(row_a), 1L, label = paste0(nm, ": item row"))

    ref <- quiet_nonprob(surveycore::get_freqs(d, sata_a))
    ref_n <- ref$n[as.character(ref[[1L]]) == "Yes"]
    expect_identical(
      as.integer(df[row_a, 3L]),
      as.integer(ref_n),
      label = paste0(nm, ": N cell")
    )
  }
})

test_that("export_topline() prints the Yes share for labelled ns_wave1 SATA items", {
  skip_if_not_installed("surveycore")
  sata_vars <- grep("^news_sources_", names(ns_wave1), value = TRUE)[1:3]
  d <- surveycore::as_survey_nonprob(ns_wave1, weights = weight)
  d <- surveycore::set_sata(d, variable = sata_vars)
  item_labels <- c("Source 1", "Source 2", "Source 3")
  d <- surveycore::set_var_label(d, variable = sata_vars, label = item_labels)
  out <- withr::local_tempfile(fileext = ".xlsx")

  topline_quiet(d, vars = tidyselect::all_of(sata_vars), file_name = out)

  expect_true(file.exists(out))
  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  for (j in seq_along(sata_vars)) {
    row_j <- topline_row(df, item_labels[[j]])
    expect_identical(length(row_j), 1L, label = paste0(sata_vars[[j]], ": row"))

    ref <- quiet_nonprob(
      surveycore::get_freqs(d, tidyselect::all_of(sata_vars[[j]]))
    )
    ref_pct <- ref$pct[as.character(ref[[1L]]) == "Yes"]
    expect_equal(
      as.numeric(df[row_j, 2L]),
      round(100 * ref_pct, 1L),
      tolerance = 1e-10,
      label = paste0(sata_vars[[j]], ": % cell")
    )
  }
})

test_that("export_topline() prints the TRUE share for a logical SATA item", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    d <- recode_sata_a(designs[[nm]], c(FALSE, TRUE))

    topline_quiet(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
    row_a <- topline_row(df, "Option A")
    expect_identical(length(row_a), 1L, label = paste0(nm, ": item row"))

    ref <- quiet_nonprob(surveycore::get_freqs(d, sata_a))
    ref_pct <- ref$pct[as.character(ref[[1L]]) == "TRUE"]
    expect_equal(
      as.numeric(df[row_a, 2L]),
      round(100 * ref_pct, 1L),
      tolerance = 1e-10,
      label = paste0(nm, ": % cell")
    )
  }
})

test_that("export_topline() prints 0 for a SATA item with no code 1", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    unlink(out)
    d <- recode_sata_a(designs[[nm]], c(0, 2), c(No = 0, Yes = 2))

    topline_quiet(d, vars = c(sata_a, sata_b, sata_c), file_name = out)

    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
    row_a <- topline_row(df, "Option A")
    expect_identical(length(row_a), 1L, label = paste0(nm, ": item row"))

    expect_identical(
      as.numeric(df[row_a, 2L]),
      0,
      label = paste0(nm, ": % cell")
    )
    expect_identical(
      as.numeric(df[row_a, 3L]),
      0,
      label = paste0(nm, ": N cell")
    )
  }
})

test_that("export_topline() prints the code-1 share for a labelled SATA item in a collection", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  coll <- surveycore::as_survey_collection(
    wave1 = recode_sata_a(designs$taylor, c(2, 1), c(Yes = 1, No = 2)),
    wave2 = recode_sata_a(designs$replicate, c(2, 1), c(Yes = 1, No = 2))
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(coll, vars = c(sata_a, sata_b, sata_c), file_name = out)

  expect_true(file.exists(out))
  df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
  row_a <- topline_row(df, "Option A")
  expect_identical(length(row_a), 1L)
  expect_gt(as.numeric(df[row_a, 2L]), 0)
})

test_that(".build_freq_frame() marks only the chosen SATA rows in sata_chosen", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  vars <- c("q1", "sata_a", "sata_b", "sata_c")

  for (nm in names(designs)) {
    d <- recode_sata_a(designs[[nm]], c(2, 1), c(Yes = 1, No = 2))
    clf <- surveycore::classify_question_type(d, tidyselect::all_of(vars))

    frame <- quiet_nonprob(
      surveyreports:::.build_freq_frame(
        d,
        vars,
        clf,
        show_eff_n = TRUE,
        emit_label_warning = FALSE
      )
    )$frame

    expect_true(
      is.logical(frame$sata_chosen),
      label = paste0(nm, ": logical")
    )
    expect_false(anyNA(frame$sata_chosen), label = paste0(nm, ": no NA"))
    chosen <- frame[frame$sata_chosen, c("variable", "value")]
    expect_identical(
      paste(chosen$variable, chosen$value),
      c("sata_a Yes", "sata_b 1", "sata_c 1"),
      label = paste0(nm, ": chosen rows")
    )
  }
})

# 13. Cover sheet ---------------------------------------------------------------
# Every workbook gains an "About" sheet as sheet 1 (spec 3.14, spec 4.1). A
# topline workbook withholds nothing and writes numeric cells, so its glossary
# holds two entries, or three under variance = "ci" (spec 3.15).

# about_sheet(), about_glossary() and cover_design() are in helper-export.R.

# TRUE when the cell's resolved font is bold. A cell with no style of its own
# takes style 0, the workbook default.
cell_is_bold <- function(wb, sheet, dims) {
  style <- unname(openxlsx2::wb_get_cell_style(wb, sheet, dims))
  style_id <- if (is.na(style) || !nzchar(style)) 0L else as.integer(style)
  xf <- wb$styles_mgr$styles$cellXfs[[style_id + 1L]]
  font_id <- as.integer(sub('.*fontId="([0-9]+)".*', "\\1", xf))
  font <- wb$styles_mgr$styles$fonts[[font_id + 1L]]
  grepl("<b/>|<b val=\"1\"/>|<b val=\"true\"/>", font)
}

topline_glossary_text <- list(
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
  )
)

test_that("export_topline() writes the About sheet first with a topline glossary (TP-06)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, variance = NULL)

    wb <- openxlsx2::wb_load(out)
    expect_identical(
      unname(wb$get_sheet_names()),
      c("About", "Topline"),
      label = paste0(nm, ": About is sheet 1")
    )
    glossary <- about_glossary(about_sheet(out))
    expect_identical(
      glossary,
      c(
        "Unweighted sample size" = topline_glossary_text$unweighted,
        "Effective sample size (ESS)" = topline_glossary_text$ess
      ),
      label = paste0(nm, ": the two sample-size terms")
    )
    expect_false(
      "Why a column is missing" %in% names(glossary),
      label = paste0(nm, ": no missing-column entry")
    )
    expect_false(
      "Percentages" %in% names(glossary),
      label = paste0(nm, ": no Percentages entry")
    )
  }
})

test_that("export_topline() writes no interval entry under variance = 'ci' (TP-06a)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, variance = "ci")

    # No topline cell shows an interval, so the glossary carries the two
    # sample-size entries and no other (spec 3.15, gap 19).
    glossary <- about_glossary(about_sheet(out))
    expect_identical(
      glossary,
      c(
        "Unweighted sample size" = topline_glossary_text$unweighted,
        "Effective sample size (ESS)" = topline_glossary_text$ess
      ),
      label = paste0(nm, ": the two sample-size terms")
    )
    expect_false(
      "Confidence intervals" %in% names(glossary),
      label = paste0(nm, ": no interval entry")
    )
    expect_false(
      "Why a column is missing" %in% names(glossary),
      label = paste0(nm, ": no missing-column entry")
    )
    expect_false(
      "Percentages" %in% names(glossary),
      label = paste0(nm, ": no Percentages entry")
    )
  }
})

test_that("export_topline() writes no withheld block on the About sheet (TP-07)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = c(q1, q2), file_name = out)

    about <- about_sheet(out)
    expect_identical(
      about$A,
      c(
        "Key",
        "What these numbers mean",
        "Unweighted sample size",
        "Effective sample size (ESS)"
      ),
      label = paste0(nm, ": header and glossary only")
    )
    expect_false(
      any(c("Subgroups not shown", "Not shown") %in% about$A),
      label = paste0(nm, ": no withheld block")
    )
  }
})

# A two-wave collection from two taylor designs, waves named w1 and w2.
cover_collection <- function(w1, w2) {
  surveycore::as_survey_collection(
    w1 = cover_design(w1),
    w2 = cover_design(w2)
  )
}

test_that("export_topline() writes one metadata block per wave in @surveys order (TC-05)", {
  skip_if_not_installed("surveycore")
  w1 <- surveycore::set_dataset_metadata(
    make_all_designs(seed = 42)$taylor,
    vendor = "Vendor One",
    survey_name = "Wave 1 Survey",
    field_end = "2024-01-31",
    field_start = "2024-01-02"
  )
  w2 <- surveycore::set_dataset_metadata(
    make_all_designs(seed = 7)$taylor,
    field_period = "Summer 2024",
    data_name = "Wave 2 Data",
    survey_name = "Wave 2 Survey",
    vendor = "Vendor Two",
    field_start = "2024-06-01"
  )
  coll <- cover_collection(w1, w2)
  expect_identical(names(coll@surveys), c("w1", "w2"))
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(coll, vars = q1, file_name = out)

  about <- about_sheet(out)
  expect_identical(about$A[[1L]], "Key")
  expect_identical(about$B[[1L]], "Value")

  # Wave 1: rows 2 to 6, then one blank row.
  expect_identical(about$A[[2L]], "w1")
  expect_true(is.na(about$B[[2L]]))
  expect_identical(
    about$A[3:6],
    c("Survey", "Vendor", "Field start", "Field end")
  )
  expect_identical(
    about$B[3:6],
    c("Wave 1 Survey", "Vendor One", "2024-01-02", "2024-01-31")
  )
  expect_true(is.na(about$A[[7L]]) && is.na(about$B[[7L]]))

  # Wave 2: rows 8 to 13, then one blank row before the glossary.
  expect_identical(about$A[[8L]], "w2")
  expect_true(is.na(about$B[[8L]]))
  expect_identical(
    about$A[9:13],
    c("Survey", "Dataset", "Vendor", "Field start", "Field period")
  )
  expect_identical(
    about$B[9:13],
    c("Wave 2 Survey", "Wave 2 Data", "Vendor Two", "2024-06-01", "Summer 2024")
  )
  expect_true(is.na(about$A[[14L]]) && is.na(about$B[[14L]]))
  expect_identical(about$A[[15L]], "What these numbers mean")
  expect_identical(sum(is.na(about$A) & is.na(about$B)), 2L)
})

test_that("export_topline() writes a bold heading for a wave with no keys (TC-06)", {
  skip_if_not_installed("surveycore")
  w1 <- surveycore::set_dataset_metadata(
    make_all_designs(seed = 42)$taylor,
    survey_name = "Wave 1 Survey"
  )
  coll <- cover_collection(w1, make_all_designs(seed = 7)$taylor)
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(coll, vars = q1, file_name = out)

  about <- about_sheet(out)
  expect_identical(
    about$A[1:6],
    c("Key", "w1", "Survey", NA, "w2", NA)
  )
  expect_identical(about$A[[7L]], "What these numbers mean")
  expect_true(is.na(about$B[[6L]]))

  wb <- openxlsx2::wb_load(out)
  expect_true(cell_is_bold(wb, "About", "A5"), label = "w2 heading is bold")
  expect_true(cell_is_bold(wb, "About", "A2"), label = "w1 heading is bold")
  expect_false(cell_is_bold(wb, "About", "A3"), label = "a key is not bold")
})

test_that("export_topline() writes the About sheet for a collection with no metadata (TC-07)", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    make_all_designs(seed = 42)$taylor,
    make_all_designs(seed = 7)$taylor
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(coll, vars = q1, file_name = out)

  wb <- openxlsx2::wb_load(out)
  expect_identical(unname(wb$get_sheet_names()), c("About", "Topline"))
  about <- about_sheet(out)
  expect_identical(
    about_glossary(about),
    c(
      "Unweighted sample size" = topline_glossary_text$unweighted,
      "Effective sample size (ESS)" = topline_glossary_text$ess
    )
  )
})

# 14. Effective N rewiring -----------------------------------------------------
# The effective N comes from surveycore::get_effective_n(), through
# .resolve_eff_n(), so it follows the rows the design tabulates: the phase-2
# subset of a twophase design and the in-domain rows of a restricted design
# (spec 1.4.1, spec 2.3, spec 3.20).

# The single-design block of the "Topline" sheet as a data frame of columns A
# to C, keyed by sheet row in the row names.
topline_block <- function(path) {
  df <- openxlsx2::wb_to_df(
    path,
    sheet = "Topline",
    col_names = FALSE,
    cols = 1:3
  )
  data.frame(
    A = as.character(df[[1L]]),
    B = as.character(df[[2L]]),
    C = as.character(df[[3L]]),
    row = as.integer(rownames(df)),
    stringsAsFactors = FALSE
  )
}

# The rows a design tabulates: the phase-2 subset of a twophase design, then
# the in-domain rows when the design carries a domain column.
in_scope_rows <- function(d) {
  keep <- rep(TRUE, nrow(d@data))
  if (S7::S7_inherits(d, surveycore::survey_twophase)) {
    keep <- keep & d@data[[d@variables$subset]]
  }
  if (surveycore::SURVEYCORE_DOMAIN_COL %in% names(d@data)) {
    keep <- keep & d@data[[surveycore::SURVEYCORE_DOMAIN_COL]]
  }
  sum(keep)
}

test_that("export_topline() reports N over the rows the design tabulates (TN-02) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    for (restricted in c(FALSE, TRUE)) {
      d <- cover_design(designs[[nm]])
      if (restricted) {
        d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d@data$group == "A"
      }
      lbl <- paste0(nm, if (restricted) " (domain)" else "")
      if (file.exists(out)) {
        file.remove(out)
      }

      topline_quiet(d, vars = q1, file_name = out, show_eff_n = TRUE)
      block <- topline_block(out)

      # The unweighted N: the N cell of the Total row.
      expected_n <- in_scope_rows(d)
      expect_identical(
        as.integer(block$C[block$A == "Total"]),
        expected_n,
        label = paste0(lbl, ": N of the Total row")
      )

      # The effective N in the percentage header is computed over the same
      # rows. The oracle's n confirms the oracle covers those rows.
      oracle <- surveycore::get_effective_n(d)
      expect_identical(
        as.integer(oracle$n),
        expected_n,
        label = paste0(lbl, ": oracle n")
      )
      header <- block$B[block$A == "Response"]
      reported_eff_n <- as.numeric(gsub("[^0-9]", "", header))
      expect_identical(
        reported_eff_n,
        round(oracle$n_eff),
        label = paste0(lbl, ": effective N in the header")
      )
    }
  }
})

test_that("export_topline() returns the path for a collection under show_eff_n (TC-08)", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    make_all_designs(seed = 42)$taylor,
    make_all_designs(seed = 7)$taylor
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  result <- withVisible(
    export_topline(coll, vars = q1, file_name = out, show_eff_n = TRUE)
  )

  expect_false(result$visible)
  expect_identical(result$value, out)
  expect_true(file.exists(out))
})

test_that("export_topline() writes no effective N in a collection header (TN-03) [numerical]", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    make_all_designs(seed = 42)$taylor,
    make_all_designs(seed = 7)$taylor
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (eff in c(FALSE, TRUE)) {
    lbl <- paste0("show_eff_n = ", eff)
    if (file.exists(out)) {
      file.remove(out)
    }

    export_topline(coll, vars = q1, file_name = out, show_eff_n = eff)

    df <- openxlsx2::wb_to_df(out, sheet = "Topline", col_names = FALSE)
    header_row <- which(as.character(df[[1L]]) == "Response")
    headers <- as.character(unlist(df[header_row, -1L]))
    headers <- headers[!is.na(headers)]

    expected <- vapply(
      names(coll@surveys),
      function(wn) {
        wave_n <- sum(surveycore::get_freqs(coll@surveys[[wn]], q1)$n)
        paste0(wn, "\n(n=", formatC(wave_n, format = "d", big.mark = ","), ")")
      },
      character(1L),
      USE.NAMES = FALSE
    )
    expect_identical(
      headers,
      c("Total", expected),
      label = paste0(lbl, ": the header row")
    )
    expect_false(
      any(grepl("Eff N", headers)),
      label = paste0(lbl, ": no effective N in any header")
    )
  }
})

test_that("export_topline() writes a whole-number effective N in the % header (TN-01) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, show_eff_n = TRUE)
    block <- topline_block(out)

    oracle <- round(surveycore::get_effective_n(d)$n_eff)
    expected <- paste0(
      "%\n(Eff N=",
      formatC(oracle, format = "d", big.mark = ","),
      ")"
    )
    expect_identical(
      block$B[block$A == "Response"],
      expected,
      label = paste0(nm, ": the percentage header")
    )
    expect_false(
      "Total" %in% c(block$B, block$C),
      label = paste0(nm, ": no header cell reads Total")
    )
  }
})

test_that("export_topline() writes a thousands separator in the effective N (TN-01) [numerical]", {
  skip_if_not_installed("surveycore")
  df <- make_survey_data(n = 2000, n_psu = 20, n_strata = 4, seed = 123)
  d <- cover_design(surveycore::as_survey(df, weights = wt))
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_topline(d, vars = q1, file_name = out, show_eff_n = TRUE)
  block <- topline_block(out)

  oracle <- round(surveycore::get_effective_n(d)$n_eff)
  expect_gte(oracle, 1000)
  expected <- paste0(
    "%\n(Eff N=",
    formatC(oracle, format = "d", big.mark = ","),
    ")"
  )
  expect_identical(block$B[block$A == "Response"], expected)
  expect_match(expected, "Eff N=[0-9],[0-9]{3}[)]$")
})

test_that("export_topline() percentages match surveycore::get_freqs() as numbers (TN-04) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, decimals = 1L)
    block <- topline_block(out)

    first <- block$row[block$A == "Response"] + 1L
    last <- block$row[block$A == "Total"] - 1L
    cells <- openxlsx2::wb_to_df(
      out,
      sheet = "Topline",
      col_names = FALSE,
      rows = first:last,
      cols = 1:2
    )
    expect_true(is.numeric(cells[[2L]]), label = paste0(nm, ": numeric cells"))

    ref <- quiet_nonprob(surveycore::get_freqs(d, q1))
    expect_identical(
      sort(as.character(cells[[1L]])),
      sort(as.character(ref[[1L]])),
      label = paste0(nm, ": response levels")
    )
    for (val in as.character(ref[[1L]])) {
      expect_equal(
        cells[[2L]][as.character(cells[[1L]]) == val],
        round(ref$pct[as.character(ref[[1L]]) == val] * 100, 1L),
        tolerance = 1e-10,
        label = paste0(nm, ": pct for '", val, "'")
      )
    }
  }
})

test_that("export_topline() writes whole-number percentages at decimals = 0 [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    result <- topline_quiet(d, vars = q1, file_name = out, decimals = 0L)
    expect_identical(result, out, label = nm)
    block <- topline_block(out)

    first <- block$row[block$A == "Response"] + 1L
    last <- block$row[block$A == "Total"] - 1L
    cells <- openxlsx2::wb_to_df(
      out,
      sheet = "Topline",
      col_names = FALSE,
      rows = first:last,
      cols = 1:2
    )
    expect_true(is.numeric(cells[[2L]]), label = paste0(nm, ": numeric cells"))

    ref <- quiet_nonprob(surveycore::get_freqs(d, q1))
    expect_identical(
      sort(as.character(cells[[1L]])),
      sort(as.character(ref[[1L]])),
      label = paste0(nm, ": response levels")
    )
    for (val in as.character(ref[[1L]])) {
      cell <- cells[[2L]][as.character(cells[[1L]]) == val]
      expect_identical(cell, round(cell), label = paste0(nm, ": whole number"))
      expect_equal(
        cell,
        round(ref$pct[as.character(ref[[1L]]) == val] * 100, 0L),
        tolerance = 1e-10,
        label = paste0(nm, ": pct for '", val, "'")
      )
    }
  }
})

# 15. Base notes fall back to the universe -------------------------------------
# A variable with no caller note takes its universe text, verbatim. A caller
# note wins. A battery or SATA block prints the universe only when every
# member carries the same text (spec 3.6).

# A design whose q1, SATA and battery columns carry variable labels, so the
# missing-label warning does not fire in a test about base notes.
note_design <- function(d) {
  surveycore::set_var_label(
    d,
    q1 = "Question one",
    sata_a = "Option A",
    sata_b = "Option B",
    sata_c = "Option C",
    bat_1 = "Item one",
    bat_2 = "Item two",
    bat_3 = "Item three"
  )
}

# Column A of the "Topline" sheet, as a character vector indexed by sheet row.
topline_col_a <- function(path) {
  df <- openxlsx2::wb_to_df(
    path,
    sheet = "Topline",
    col_names = FALSE,
    cols = 1L,
    skip_empty_rows = FALSE
  )
  as.character(df[[1L]])
}

test_that("export_topline() writes the universe as the base note, verbatim (TP-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  universe <- "Asked of all U.S. adults."

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_universe(note_design(designs[[nm]]), q1 = universe)

    topline_quiet(d, vars = q1, file_name = out)
    col_a <- topline_col_a(out)

    expect_identical(col_a[[1L]], "Question one", label = paste0(nm, ": title"))
    expect_identical(col_a[[2L]], universe, label = paste0(nm, ": base note"))
    expect_identical(col_a[[3L]], "Response", label = paste0(nm, ": header"))
    # No "Base:" prefix is added anywhere (spec 3.6).
    expect_false(
      any(startsWith(col_a, "Base:"), na.rm = TRUE),
      label = paste0(nm, ": no Base: prefix")
    )
  }
})

test_that("export_topline() writes the caller's note over the universe (TP-02)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_universe(note_design(designs[[nm]]), q1 = "Adults")

    topline_quiet(
      d,
      vars = q1,
      file_name = out,
      base_notes = c(q1 = "Caller text")
    )
    col_a <- topline_col_a(out)

    expect_identical(col_a[[2L]], "Caller text", label = paste0(nm, ": note"))
    expect_false(
      "Adults" %in% col_a,
      label = paste0(nm, ": the universe is not written")
    )
  }
})

test_that("export_topline() prints a battery universe its members agree on (TP-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")
  universe <- "Rated by all adults."

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_universe(
      note_design(designs[[nm]]),
      bat_1 = universe,
      bat_2 = universe,
      bat_3 = universe
    )

    topline_quiet(d, vars = c(bat_1, bat_2, bat_3), file_name = out)
    col_a <- topline_col_a(out)

    expect_identical(
      col_a[[1L]],
      "Please rate the following items:",
      label = paste0(nm, ": preface")
    )
    expect_identical(col_a[[2L]], universe, label = paste0(nm, ": base note"))
    expect_identical(
      sum(col_a == universe, na.rm = TRUE),
      1L,
      label = paste0(nm, ": one base-note row")
    )
    expect_identical(col_a[[3L]], "Item one", label = paste0(nm, ": item"))
  }
})

test_that("export_topline() prints no battery universe its members disagree on (TP-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")
  universe <- "Rated by all adults."
  other <- "Rated by parents."

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_universe(
      note_design(designs[[nm]]),
      bat_1 = universe,
      bat_2 = other,
      bat_3 = universe
    )

    topline_quiet(d, vars = c(bat_1, bat_2, bat_3), file_name = out)
    col_a <- topline_col_a(out)

    expect_identical(
      sum(col_a %in% c(universe, other)),
      0L,
      label = paste0(nm, ": no base-note row")
    )
    expect_identical(col_a[[2L]], "Item one", label = paste0(nm, ": item"))
  }
})

# The topline battery writes each sub-item as its own table, so a caller note
# stays under its own sub-item and the universe is written once under the
# preface. A caller entry on the first member wins the block, as in
# export_crosstab(), so the universe is then not written (spec 3.6).
test_that("export_topline() lets a battery caller note win over an agreed universe", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")
  universe <- "Rated by all adults."

  for (nm in names(designs)) {
    d <- surveycore::set_universe(
      note_design(designs[[nm]]),
      bat_1 = universe,
      bat_2 = universe,
      bat_3 = universe
    )

    # A caller note on the first member: the block prints no universe.
    if (file.exists(out)) {
      file.remove(out)
    }
    topline_quiet(
      d,
      vars = c(bat_1, bat_2, bat_3),
      file_name = out,
      base_notes = c(bat_1 = "Caller one")
    )
    col_a <- topline_col_a(out)
    expect_identical(col_a[[2L]], "Item one", label = paste0(nm, ": first"))
    expect_identical(col_a[[3L]], "Caller one", label = paste0(nm, ": caller"))
    expect_false(universe %in% col_a, label = paste0(nm, ": no universe"))

    # A caller note on a later member: the block prints the universe once,
    # and the caller note stays under its own sub-item.
    file.remove(out)
    topline_quiet(
      d,
      vars = c(bat_1, bat_2, bat_3),
      file_name = out,
      base_notes = c(bat_3 = "Caller three")
    )
    col_a <- topline_col_a(out)
    expect_identical(col_a[[2L]], universe, label = paste0(nm, ": block note"))
    expect_identical(
      sum(col_a == universe, na.rm = TRUE),
      1L,
      label = paste0(nm, ": one universe row")
    )
    row_3 <- which(col_a == "Item three")[[1L]]
    expect_identical(
      col_a[[row_3 + 1L]],
      "Caller three",
      label = paste0(nm, ": caller under its item")
    )
  }
})

# 16. Selection guards ----------------------------------------------------------
# export_topline() runs the design-variable check and then the role guard on
# `vars`, after the tidy-select resolution and before classification (spec
# 3.10, spec 3.11). The topline presentation does not change (spec 4.1, spec
# 4.2). cover_design() labels q1 as "Question one" and q2 as "Question two",
# so a block is found by its title.

test_that("export_topline() drops a free_text column from vars (TP-05)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_var_extra(
      cover_design(designs[[nm]]),
      q2 = list(role = "free_text")
    )

    expect_warning(
      topline_quiet(d, vars = c(q1, q2), file_name = out),
      class = "surveyreports_warning_role_dropped"
    )
    col_a <- topline_col_a(out)

    expect_true("Question one" %in% col_a, label = paste0(nm, ": q1 block"))
    expect_false("Question two" %in% col_a, label = paste0(nm, ": no q2 block"))
  }
})

# The class alone: XE-12, in export_crosstab(), snapshots the `vars` wording,
# and both functions raise the same text for the same argument.
test_that("export_topline() aborts when vars names the design's weight column (TE-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    expect_error(
      export_topline(d, vars = c(q1, wt), file_name = out),
      class = "surveyreports_error_design_variable_selected"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file written"))
  }
})

# tidyselect raises its external-vector deprecation with the class
# lifecycle_warning_deprecated when a bare character vector reaches a
# selection. testthat sets lifecycle_verbosity to "warning", so the warning
# fires on every call here, not once per session.
test_that("export_topline() raises no tidyselect deprecation warning (TP-08)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    expect_no_warning(
      topline_quiet(d, vars = c(q1, q2), file_name = out),
      class = "lifecycle_warning_deprecated"
    )
    expect_true(file.exists(out), label = paste0(nm, ": file written"))
  }
})

test_that("export_topline() aborts when every vars column is non-substantive (TE-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_var_extra(
      cover_design(designs[[nm]]),
      q1 = list(role = "free_text"),
      q2 = list(role = "paradata")
    )

    expect_error(
      export_topline(d, vars = c(q1, q2), file_name = out),
      class = "surveyreports_error_vars_all_dropped"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file written"))
  }

  d <- surveycore::set_var_extra(
    cover_design(designs$taylor),
    q1 = list(role = "free_text"),
    q2 = list(role = "paradata")
  )
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = c(q1, q2), file_name = out)
  )
})

# The class alone: the section 8 block snapshots this class's message.
test_that("export_topline() rejects a plain data frame (TE-02)", {
  df <- make_survey_data(seed = 42)
  out <- withr::local_tempfile(fileext = ".xlsx")
  if (file.exists(out)) {
    file.remove(out)
  }

  expect_error(
    export_topline(df, vars = c(q1, q2), file_name = out),
    class = "surveyreports_error_not_survey_object"
  )
  expect_false(file.exists(out))
})

# surveycore exports no filter verb, so the all-FALSE domain is written into
# the domain column directly, as surveytidy's filter() would leave it. The
# empty-domain check runs at step 3, before the role guard at step 6, so the
# role warning for q2 must never fire (spec 3.11).
test_that("export_topline() aborts on an empty domain before the role guard (TE-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  empty_domain_design <- function(d) {
    d <- surveycore::set_var_extra(
      cover_design(d),
      q2 = list(role = "free_text")
    )
    d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- rep(FALSE, nrow(d@data))
    d
  }

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- empty_domain_design(designs[[nm]])

    expect_no_warning(
      expect_error(
        export_topline(d, vars = c(q1, q2), file_name = out),
        class = "surveyreports_error_empty_domain"
      ),
      class = "surveyreports_warning_role_dropped"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file written"))
  }

  d <- empty_domain_design(designs$taylor)
  expect_snapshot(
    error = TRUE,
    export_topline(d, vars = c(q1, q2), file_name = out)
  )
})

# The class alone: the TE-03 block snapshots it. The "i" bullet names the
# wave whose domain excludes every row.
test_that("export_topline() aborts when one wave's domain excludes every row", {
  skip_if_not_installed("surveycore")
  w2 <- make_all_designs(seed = 7)$taylor
  w2@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- rep(FALSE, nrow(w2@data))
  coll <- cover_collection(make_all_designs(seed = 42)$taylor, w2)
  out <- withr::local_tempfile(fileext = ".xlsx")
  if (file.exists(out)) {
    file.remove(out)
  }

  expect_error(
    export_topline(coll, vars = q1, file_name = out),
    class = "surveyreports_error_empty_domain",
    regexp = "w2"
  )
  expect_false(file.exists(out))
})

# The class alone: XV-01, in export_crosstab(), snapshots the `vars` wording,
# and both functions run the same guard on `vars`.
test_that("export_topline() warns once for a dropped column and still writes the file (TW-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_var_extra(
      cover_design(designs[[nm]]),
      q2 = list(role = "free_text")
    )

    expect_warning(
      result <- topline_quiet(d, vars = c(q1, q2), file_name = out),
      class = "surveyreports_warning_role_dropped"
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file written"))
  }
})

# The class alone: XV-07, in export_crosstab(), snapshots this class.
test_that("export_topline() keeps a column with an unknown role and warns (TW-02)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- surveycore::set_var_extra(
      cover_design(designs[[nm]]),
      q2 = list(role = "curiosity")
    )

    expect_warning(
      result <- topline_quiet(d, vars = c(q1, q2), file_name = out),
      class = "surveyreports_warning_unknown_role"
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file written"))
    col_a <- topline_col_a(out)
    expect_true("Question two" %in% col_a, label = paste0(nm, ": q2 block"))
  }
})

# TP-09 to TP-12 are the scope-boundary rows: the topline presentation does
# not take the crosstab changes (spec 4.1, spec 4.2).

test_that("export_topline() keeps the percentage cells numeric (TP-09)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out)
    block <- topline_block(out)

    first <- block$row[block$A == "Response"] + 1L
    last <- block$row[block$A == "Total"] - 1L
    cells <- openxlsx2::wb_to_df(
      out,
      sheet = "Topline",
      col_names = FALSE,
      rows = first:last,
      cols = 2L
    )
    expect_identical(nrow(cells), 3L, label = paste0(nm, ": three responses"))
    expect_true(is.numeric(cells[[1L]]), label = paste0(nm, ": numeric cells"))
    expect_false(anyNA(cells[[1L]]), label = paste0(nm, ": no blank cell"))
  }
})

test_that("export_topline() still writes the N column (TP-10)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, show_n = TRUE)
    block <- topline_block(out)

    expect_identical(
      c(block$B[block$A == "Response"], block$C[block$A == "Response"]),
      c("%", "N"),
      label = paste0(nm, ": the heading cells")
    )
  }
})

test_that("export_topline() keeps the effective N in the % header (TP-11)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- cover_design(designs[[nm]])

    topline_quiet(d, vars = q1, file_name = out, show_eff_n = TRUE)
    col_a <- topline_col_a(out)
    block <- topline_block(out)

    expect_match(
      block$B[block$A == "Response"],
      "^%\n\\(Eff N=[0-9,]+\\)$",
      label = paste0(nm, ": the % header")
    )
    expect_false(
      any(grepl("sample size", col_a, ignore.case = TRUE)),
      label = paste0(nm, ": no sample-size row")
    )
  }
})

test_that("export_topline() never withholds a tiny subgroup (TP-12)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  withheld_classes <- c(
    "surveyreports_warning_subgroup_withheld",
    "surveyreports_warning_banner_all_withheld",
    "surveyreports_warning_full_sample_below_min"
  )

  for (nm in names(designs)) {
    d <- cover_design(designs[[nm]])
    # Two phase-2 rows, so the response is tabulated on every design.
    tiny <- which(d@data$in_phase2)[1:2]
    d@data$q1[tiny] <- "Rare"

    for (cls in withheld_classes) {
      if (file.exists(out)) {
        file.remove(out)
      }
      expect_no_warning(
        topline_quiet(d, vars = q1, file_name = out),
        class = cls
      )
    }
    col_a <- topline_col_a(out)
    expect_true("Rare" %in% col_a, label = paste0(nm, ": the tiny response"))
  }
})

test_that("export_topline() renders a SATA block in its own shape (TP-13)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- note_design(designs[[nm]])

    topline_quiet(
      d,
      vars = c(sata_a, sata_b, sata_c),
      file_name = out,
      base_notes = NULL
    )
    col_a <- topline_col_a(out)

    # One block: the preface, one "Item" heading, one row per item. Three
    # single-response blocks would write three titles and three "Response"
    # headings; a battery would write "Response" under each item.
    expect_identical(
      col_a,
      c(
        "Which of the following apply to you?",
        "Item",
        "Option A",
        "Option B",
        "Option C"
      ),
      label = paste0(nm, ": column A")
    )
    block <- topline_block(out)
    expect_identical(
      c(block$B[block$A == "Item"], block$C[block$A == "Item"]),
      c("%", "N"),
      label = paste0(nm, ": the heading cells")
    )
  }
})

# A collection branches every metadata read on the design type: surveycore's
# universe and var_extra readers abort on a survey_collection (spec 1.5). The
# two waves are the taylor designs at seed 42 and seed 7.

test_that("export_topline() writes a universe note for a collection (TC-01)", {
  skip_if_not_installed("surveycore")
  universe <- "Asked of all adults."
  coll <- cover_collection(
    surveycore::set_universe(make_all_designs(seed = 42)$taylor, q1 = universe),
    surveycore::set_universe(make_all_designs(seed = 7)$taylor, q1 = universe)
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  result <- withVisible(export_topline(coll, vars = q1, file_name = out))

  expect_false(result$visible)
  expect_identical(result$value, out)
  expect_true(file.exists(out))
  col_a <- topline_col_a(out)
  expect_identical(col_a[[1L]], "Question one")
  expect_identical(col_a[[2L]], universe)
})

test_that("export_topline() writes no universe that differs across waves (TC-02)", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    surveycore::set_universe(
      make_all_designs(seed = 42)$taylor,
      q1 = "Asked of all adults."
    ),
    surveycore::set_universe(
      make_all_designs(seed = 7)$taylor,
      q1 = "Asked of parents."
    )
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  result <- export_topline(coll, vars = q1, file_name = out)

  expect_identical(result, out)
  col_a <- topline_col_a(out)
  expect_identical(col_a[[2L]], "Response")
  expect_false(
    any(c("Asked of all adults.", "Asked of parents.") %in% col_a)
  )
})

test_that("export_topline() runs the role guard on a collection (TC-03)", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    surveycore::set_var_extra(
      make_all_designs(seed = 42)$taylor,
      q1 = list(role = "item")
    ),
    surveycore::set_var_extra(
      make_all_designs(seed = 7)$taylor,
      q1 = list(role = "item")
    )
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  result <- withVisible(
    export_topline(coll, vars = c(q1, q2), file_name = out)
  )

  expect_false(result$visible)
  expect_identical(result$value, out)
  col_a <- topline_col_a(out)
  expect_true("Question one" %in% col_a)
  expect_true("Question two" %in% col_a)
})

test_that("export_topline() keeps a column whose role differs between waves (TC-04)", {
  skip_if_not_installed("surveycore")
  coll <- cover_collection(
    surveycore::set_var_extra(
      make_all_designs(seed = 42)$taylor,
      q2 = list(role = "paradata")
    ),
    make_all_designs(seed = 7)$taylor
  )
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_no_warning(
    result <- export_topline(coll, vars = c(q1, q2), file_name = out),
    class = "surveyreports_warning_role_dropped"
  )

  expect_identical(result, out)
  col_a <- topline_col_a(out)
  expect_true("Question two" %in% col_a)
})

# 17. The all-NA drop ----------------------------------------------------------
# A variable with no non-missing value leaves the "Topline" sheet at step 9 of
# the topline order of spec 3.11, with one warning that names every dropped
# variable, or an error when no variable is left (spec 3.17, spec 3.18,
# spec 4.1). The topline rows of this section take no snapshot: XV-14 and
# XE-16 in test-export-crosstab.R snapshot both classes (spec 5.2).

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

# Every row of the "Topline" sheet as a data frame, blank rows kept.
topline_rows <- function(path) {
  openxlsx2::wb_to_df(
    path,
    sheet = "Topline",
    col_names = FALSE,
    skip_empty_rows = FALSE
  )
}

# Every non-blank cell of the "Topline" sheet, as a character vector.
topline_text <- function(path) {
  cells <- as.character(unlist(topline_rows(path)))
  cells[!is.na(cells)]
}

# The positions of each name in a condition message, in the order given. A
# name the message does not hold gives -1.
name_positions <- function(cnd, names) {
  vapply(
    names,
    function(v) as.integer(regexpr(v, conditionMessage(cnd), fixed = TRUE)),
    integer(1L)
  )
}

# The two-wave collections of the test-spec, with q3 all-NA in one wave. q1
# carries a variable label in both waves; q3 carries none, so its block title
# is q3. The q3 values alternate, so the result does not depend on the seed.
na_wave_collections <- function() {
  w_val <- make_all_designs(seed = 42)$taylor
  w_val@data$q3 <- rep(c("Yes", "No"), length.out = nrow(w_val@data))
  w_val <- surveycore::set_var_label(w_val, q1 = "Question one")
  w_na <- make_all_designs(seed = 7)$taylor
  w_na@data$q3 <- NA_character_
  w_na <- surveycore::set_var_label(w_na, q1 = "Question one")
  list(
    coll_na_first = surveycore::as_survey_collection(w1 = w_na, w2 = w_val),
    coll_na_second = surveycore::as_survey_collection(w1 = w_val, w2 = w_na)
  )
}

test_that("export_topline() drops an all-NA variable (XX-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    fresh_path(ref)
    lbl <- paste0("export_topline(), ", nm)
    d <- note_design(designs[[nm]])

    w <- expect_warning(
      result <- topline_quiet(d, vars = c(q1, all_na_var), file_name = out),
      class = "surveyreports_warning_all_na_dropped"
    )
    topline_quiet(d, vars = q1, file_name = ref)

    expect_identical(result, out, label = paste0(lbl, ": the path"))
    expect_match(
      conditionMessage(w),
      "all_na_var",
      fixed = TRUE,
      label = paste0(lbl, ": names all_na_var")
    )
    expect_false(
      "all_na_var" %in% topline_text(out),
      label = paste0(lbl, ": no all_na_var cell")
    )
    expect_identical(
      topline_rows(out),
      topline_rows(ref),
      label = paste0(lbl, ": the q1 block as with vars = q1")
    )
  }
})

test_that("export_topline() names every dropped all-NA variable in one warning (TW-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- designs[[nm]]
    d@data$all_na_2 <- NA_character_

    w_label <- expect_warning(
      w_na <- expect_warning(
        result <- topline_quiet(
          d,
          vars = c(q1, all_na_var, q2, all_na_2),
          file_name = out
        ),
        class = "surveyreports_warning_all_na_dropped"
      ),
      class = "surveyreports_warning_missing_variable_label"
    )

    pos <- name_positions(w_na, c("all_na_var", "all_na_2", "q1", "q2"))
    expect_true(pos[["all_na_var"]] > 0L, label = paste0(nm, ": all_na_var"))
    expect_true(
      pos[["all_na_2"]] > pos[["all_na_var"]],
      label = paste0(nm, ": all_na_2 after all_na_var")
    )
    expect_identical(
      unname(pos[c("q1", "q2")]),
      c(-1L, -1L),
      label = paste0(nm, ": names neither q1 nor q2")
    )
    expect_identical(
      unname(name_positions(w_label, c("all_na_var", "all_na_2"))),
      c(-1L, -1L),
      label = paste0(nm, ": the label warning names no dropped variable")
    )

    expect_identical(result, out, label = paste0(nm, ": the path"))
    col_a <- topline_col_a(out)
    expect_true(
      all(c("q1", "q2") %in% col_a),
      label = paste0(nm, ": the q1 and q2 blocks")
    )
  }
})

test_that("export_topline() aborts when every variable is all-NA (TE-05)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- designs[[nm]]
    d@data$all_na_2 <- NA_character_

    expect_error(
      topline_quiet(d, vars = c(all_na_var, all_na_2), file_name = out),
      class = "surveyreports_error_vars_all_na"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file"))
  }
})

test_that("export_topline() muffles the surveycore all-NA warning (TW-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_var_label(
      designs[[nm]],
      all_na_var = "No answers",
      q1 = "Question one"
    )

    expect_no_warning(
      w <- expect_warning(
        topline_quiet(d, vars = c(all_na_var, q1), file_name = out),
        class = "surveyreports_warning_all_na_dropped"
      ),
      class = "surveycore_warning_all_na_freqs"
    )

    expect_match(
      conditionMessage(w),
      "all_na_var",
      fixed = TRUE,
      label = paste0(nm, ": names all_na_var")
    )
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
  }
})

test_that("export_topline() keeps a group whose other items survive (XX-14)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  vars_all <- c("q1", "sata_a", "sata_b", "sata_c", "bat_1", "bat_2", "bat_3")
  sata_preface <- "Which of the following apply to you?"
  bat_preface <- "Please rate the following items:"

  for (nm in names(designs)) {
    fresh_path(out)
    lbl <- paste0("export_topline(), ", nm)
    d <- set_all_na(cover_design(designs[[nm]]), c("sata_a", "bat_1"))

    w <- expect_warning(
      topline_quiet(d, vars = tidyselect::all_of(vars_all), file_name = out),
      class = "surveyreports_warning_all_na_dropped"
    )

    pos <- name_positions(w, c("sata_a", "bat_1"))
    expect_true(pos[["sata_a"]] > 0L, label = paste0(lbl, ": names sata_a"))
    expect_true(
      pos[["bat_1"]] > pos[["sata_a"]],
      label = paste0(lbl, ": bat_1 after sata_a")
    )
    text <- topline_text(out)
    expect_true(
      all(c(sata_preface, bat_preface) %in% text),
      label = paste0(lbl, ": both group prefaces")
    )
    expect_true(
      all(c("sata_b", "sata_c", "bat_2", "bat_3") %in% text),
      label = paste0(lbl, ": the surviving items")
    )
    expect_false(
      any(c("sata_a", "bat_1") %in% text),
      label = paste0(lbl, ": no dropped item")
    )

    fresh_path(out)
    d <- set_all_na(d, "bat_2")

    w <- expect_warning(
      topline_quiet(d, vars = tidyselect::all_of(vars_all), file_name = out),
      class = "surveyreports_warning_all_na_dropped"
    )

    pos <- name_positions(w, c("bat_1", "bat_2"))
    expect_true(pos[["bat_1"]] > 0L, label = paste0(lbl, ": names bat_1"))
    expect_true(
      pos[["bat_2"]] > pos[["bat_1"]],
      label = paste0(lbl, ": bat_2 after bat_1")
    )
    text <- topline_text(out)
    expect_true(
      all(c(bat_preface, "bat_3") %in% text),
      label = paste0(lbl, ": bat_3 under the battery preface")
    )
    expect_false(
      any(c("bat_1", "bat_2") %in% text),
      label = paste0(lbl, ": no dropped battery item")
    )
  }
})

test_that("export_topline() drops a group whose every item is all-NA (XX-15)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  bat_vars <- c("bat_1", "bat_2", "bat_3")

  for (nm in names(designs)) {
    fresh_path(out)
    lbl <- paste0("export_topline(), ", nm)
    d <- set_all_na(cover_design(designs[[nm]]), bat_vars)

    w <- expect_warning(
      result <- topline_quiet(
        d,
        vars = c(q1, bat_1, bat_2, bat_3),
        file_name = out
      ),
      class = "surveyreports_warning_all_na_dropped"
    )

    pos <- name_positions(w, bat_vars)
    expect_true(all(pos > 0L), label = paste0(lbl, ": names every item"))
    expect_false(is.unsorted(pos), label = paste0(lbl, ": input order"))
    expect_identical(result, out, label = paste0(lbl, ": the path"))
    text <- topline_text(out)
    expect_true("Question one" %in% text, label = paste0(lbl, ": q1 block"))
    expect_false(
      any(c("Please rate the following items:", bat_vars) %in% text),
      label = paste0(lbl, ": no battery block")
    )
  }
})

test_that("export_topline() drops a variable all-NA inside the domain only (XX-16)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  dom_label <- "Asked outside group A"

  for (nm in names(designs)) {
    lbl <- paste0("export_topline(), ", nm)
    d <- note_design(designs[[nm]])
    d@data$dom_na <- ifelse(d@data$group == "A", NA_character_, d@data$q1)
    d <- surveycore::set_var_label(d, dom_na = dom_label)
    d_dom <- d
    d_dom@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d_dom@data$group == "A"

    fresh_path(out)
    w <- expect_warning(
      topline_quiet(d_dom, vars = c(q1, dom_na), file_name = out),
      class = "surveyreports_warning_all_na_dropped"
    )
    expect_match(
      conditionMessage(w),
      "dom_na",
      fixed = TRUE,
      label = paste0(lbl, ": names dom_na")
    )
    expect_false(
      dom_label %in% topline_text(out),
      label = paste0(lbl, ": no dom_na block on the domain")
    )

    fresh_path(out)
    expect_no_warning(
      topline_quiet(d, vars = c(q1, dom_na), file_name = out)
    )
    expect_true(
      dom_label %in% topline_text(out),
      label = paste0(lbl, ": the dom_na block without the domain")
    )
  }
})

test_that("export_topline() keeps a variable all-NA in one wave of a collection (TC-09)", {
  skip_if_not_installed("surveycore")
  colls <- na_wave_collections()
  out <- withr::local_tempfile(fileext = ".xlsx")
  expected <- list(
    coll_na_first = c("Total", "w2"),
    coll_na_second = c("Total", "w1")
  )

  for (nm in names(colls)) {
    fresh_path(out)

    expect_no_warning(
      expect_warning(
        result <- export_topline(
          colls[[nm]],
          vars = c(q1, q3),
          file_name = out
        ),
        class = "surveyreports_warning_missing_variable_label"
      ),
      class = "surveyreports_warning_all_na_dropped"
    )

    expect_identical(result, out, label = paste0(nm, ": the path"))
    rows <- topline_rows(out)
    title_row <- match("q3", as.character(rows[[1L]]))
    expect_false(is.na(title_row), label = paste0(nm, ": the q3 block"))
    headings <- as.character(unlist(rows[title_row + 1L, -1L]))
    headings <- headings[!is.na(headings)]
    expect_identical(
      sub("\n.*$", "", headings),
      expected[[nm]],
      label = paste0(nm, ": the q3 headings")
    )
  }
})

test_that("export_topline() drops a variable all-NA in every wave of a collection (TC-10)", {
  skip_if_not_installed("surveycore")
  w1 <- surveycore::set_var_label(
    make_all_designs(seed = 42)$taylor,
    q1 = "Question one",
    q2 = "Question two"
  )
  w2 <- surveycore::set_var_label(
    make_all_designs(seed = 7)$taylor,
    q1 = "Question one",
    q2 = "Question two"
  )
  coll <- surveycore::as_survey_collection(w1 = w1, w2 = w2)
  out <- withr::local_tempfile(fileext = ".xlsx")

  w <- expect_warning(
    result <- export_topline(
      coll,
      vars = c(q1, q2, all_na_var),
      file_name = out
    ),
    class = "surveyreports_warning_all_na_dropped"
  )

  expect_identical(result, out)
  expect_match(conditionMessage(w), "all_na_var", fixed = TRUE)
  text <- topline_text(out)
  expect_true(all(c("Question one", "Question two") %in% text))
  expect_false("all_na_var" %in% text)
})

# 18. The Total row -------------------------------------------------------------
# export_crosstab() no longer writes a `Total` row of `100%` cells. The topline
# keeps its row until the topline pass (spec 4.2).

test_that("export_topline() still writes its Total row of 100% cells", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- cover_design(designs[[nm]])
    topline_quiet(d, vars = q1, file_name = out)
    block <- topline_block(out)

    total <- block[block$A %in% "Total", ]
    expect_identical(nrow(total), 1L, label = paste0(nm, ": one Total row"))
    expect_identical(total$B, "100%", label = paste0(nm, ": 100%"))
    # The Total row closes the block: it sits below every response row.
    values <- as.character(
      suppressWarnings(
        surveycore::get_freqs(d, q1),
        classes = "surveycore_warning_nonprob_srs_fallback"
      )[[1L]]
    )
    expect_true(
      all(total$row > block$row[block$A %in% values]),
      label = paste0(nm, ": below the responses")
    )
  }
})

# 19. House style: the About sheet of a collection -----------------------------
# The About sheet takes house style B1 in both export functions (spec
# 3.21.5). The readers are in helper-house-style.R. TY-01 to TY-09 and TY-11,
# the "Topline" sheet itself, belong to a later change.

test_that("export_topline() styles the About sheet of a collection (TY-10)", {
  skip_if_not_installed("surveycore")
  w1 <- surveycore::set_dataset_metadata(
    make_all_designs(seed = 42)$taylor,
    vendor = "Vendor One",
    survey_name = "Wave 1 Survey",
    field_end = "2024-01-31",
    field_start = "2024-01-02"
  )
  w2 <- surveycore::set_dataset_metadata(
    make_all_designs(seed = 7)$taylor,
    field_period = "Summer 2024",
    data_name = "Wave 2 Data",
    survey_name = "Wave 2 Survey",
    vendor = "Vendor Two",
    field_start = "2024-06-01"
  )
  out <- withr::local_tempfile(fileext = ".xlsx")
  export_topline(cover_collection(w1, w2), vars = q1, file_name = out)

  about <- about_sheet(out)
  expect_identical(about$A[c(1L, 2L, 8L)], c("Key", "w1", "w2"))
  wb <- openxlsx2::wb_load(out)
  heading <- list(
    font = "Calibri",
    size = 11,
    bold = TRUE,
    colour = hs_navy,
    fill = "FFDDE5F0",
    h = "left",
    v = "center",
    wrap = TRUE,
    bottom = hs_rule_heading
  )
  for (row in c(1L, 2L, 8L)) {
    for (col in 1:2) {
      expect_hs_style(wb, "About", row, col, heading, "collection")
    }
  }

  # Each wave block is boxed from its wave-name row to its last key row.
  waves <- list(w1 = 2:6, w2 = 8:13)
  for (w in names(waves)) {
    rows <- waves[[w]]
    for (col in 1:2) {
      expect_identical(
        hs_style_at(wb, "About", min(rows), col)$top,
        hs_box,
        label = paste0(w, ": box top, column ", col)
      )
      expect_identical(
        hs_style_at(wb, "About", max(rows), col)$bottom,
        hs_box,
        label = paste0(w, ": box bottom, column ", col)
      )
    }
    for (row in rows) {
      expect_identical(
        hs_style_at(wb, "About", row, 1L)$left,
        hs_box,
        label = paste0(w, ": A", row, " left")
      )
      expect_identical(
        hs_style_at(wb, "About", row, 2L)$right,
        hs_box,
        label = paste0(w, ": B", row, " right")
      )
    }
  }

  expect_identical(hs_widths(wb, "About")[1:2], c(44L, 90L))
  expect_true(hs_grid_hidden(wb, "About"))
})

# 20. House style: the Topline sheet -------------------------------------------
# The "Topline" sheet takes house style B1 (spec 3.21.4). The look changes and
# no value does: TP-09 to TP-12 and TN-04 hold the content. The readers and
# expected_height() are in helper-house-style.R. Every row runs on the taylor
# design of make_all_designs(seed = 42), backed by the table-shape test of
# section 1, except TY-09, which runs on the two-wave collection of TC-01.

# Writes a topline workbook and loads it back.
ty_write <- function(d, out, ...) {
  fresh_path(out)
  topline_quiet(d, file_name = out, ...)
  openxlsx2::wb_load(out)
}

# The cell styles of spec 3.21.4, as the readers of helper-house-style.R
# return them.
ty_title <- list(
  font = "Calibri",
  size = 12,
  bold = TRUE,
  colour = "FFFFFFFF",
  fill = hs_navy,
  h = "left",
  v = "center",
  wrap = TRUE,
  indent = 1L
)
ty_note <- list(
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
ty_heading <- list(
  font = "Calibri",
  size = 11,
  bold = TRUE,
  colour = hs_navy,
  fill = "FFDDE5F0",
  v = "center",
  wrap = TRUE,
  bottom = hs_rule_heading
)
ty_item_heading <- list(
  font = "Calibri",
  size = 11,
  bold = TRUE,
  colour = hs_navy,
  fill = "none",
  h = "left",
  v = "center",
  wrap = TRUE
)

# The q1 block of the TY-02 call: title, base note, heading, the three
# response rows and the Total row, in columns A to C.
ty_q1_rows <- list(title = 1L, note = 2L, heading = 3L, body = 4:6, total = 7L)

ty_q1_call <- function(d, out) {
  ty_write(
    note_design(d),
    out,
    vars = q1,
    show_n = TRUE,
    base_notes = c(q1 = "Base: all adults")
  )
}

# The rows of each battery item table: the item heading row, the heading row,
# the body rows and the Total row, found from column A.
ty_item_rows <- function(path, labels) {
  col_a <- topline_col_a(path)
  lapply(stats::setNames(labels, labels), function(label) {
    h <- match(label, col_a)
    total <- h + match("Total", col_a[seq.int(h + 1L, length(col_a))])
    list(
      item = h,
      heading = h + 1L,
      body = seq.int(h + 2L, total - 1L),
      total = total
    )
  })
}

test_that("export_topline() sets the base font, hides gridlines and sets no pane (TY-01)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- ty_write(
      note_design(designs[[nm]]),
      out,
      vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3)
    )

    font <- hs_first_font(wb)
    expect_match(font, '<name val="Calibri"/>', fixed = TRUE, label = nm)
    expect_match(font, '<sz val="11"/>', fixed = TRUE, label = nm)
    expect_match(font, '<color rgb="FF000000"/>', fixed = TRUE, label = nm)
    expect_false(
      grepl("<scheme", font, fixed = TRUE),
      label = paste0(nm, ": no scheme")
    )
    for (sheet in c("About", "Topline")) {
      expect_true(
        hs_grid_hidden(wb, sheet),
        label = paste0(nm, ": ", sheet, " hides the gridlines")
      )
    }
    expect_identical(hs_pane(wb, "Topline"), "", label = paste0(nm, ": pane"))
  }
})

test_that("export_topline() styles the single-response block (TY-02)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  r <- ty_q1_rows

  for (nm in names(designs)) {
    wb <- ty_q1_call(designs[[nm]], out)
    col_a <- topline_col_a(out)
    expect_identical(
      col_a[c(r$heading, r$total)],
      c("Response", "Total"),
      label = paste0(nm, ": the block rows")
    )

    expect_hs_style(wb, "Topline", r$title, 1L, ty_title, nm)
    expect_true("A1:C1" %in% hs_merges(wb, "Topline"), label = nm)
    expect_true("A2:C2" %in% hs_merges(wb, "Topline"), label = nm)
    expect_hs_style(wb, "Topline", r$note, 1L, ty_note, nm)

    for (col in 1:3) {
      expect_hs_style(wb, "Topline", r$heading, col, ty_heading, nm)
    }
    expect_hs_style(wb, "Topline", r$heading, 1L, list(h = "left"), nm)
    for (col in 2:3) {
      expect_hs_style(wb, "Topline", r$heading, col, list(h = "center"), nm)
    }

    for (row in r$body) {
      expect_hs_style(
        wb,
        "Topline",
        row,
        1L,
        list(
          font = "Calibri",
          size = 11,
          bold = FALSE,
          colour = "FF000000",
          h = "left",
          v = "center",
          wrap = TRUE
        ),
        nm
      )
      expect_true(hs_is_number(wb, "Topline", row, 2L), label = nm)
      expect_hs_style(
        wb,
        "Topline",
        row,
        2L,
        list(size = 11, h = "right", v = "center", numfmt = "General"),
        nm
      )
      expect_true(hs_is_number(wb, "Topline", row, 3L), label = nm)
      expect_hs_style(
        wb,
        "Topline",
        row,
        3L,
        list(size = 11, h = "right", v = "center", numfmt = "#,##0"),
        nm
      )
    }

    total <- list(
      font = "Calibri",
      size = 11,
      bold = TRUE,
      colour = "FF000000",
      v = "center",
      top = hs_rule_counts
    )
    for (col in 1:3) {
      expect_hs_style(wb, "Topline", r$total, col, total, nm)
    }
    expect_hs_style(wb, "Topline", r$total, 1L, list(h = "left"), nm)
    expect_hs_style(wb, "Topline", r$total, 2L, list(h = "right"), nm)
    expect_hs_style(
      wb,
      "Topline",
      r$total,
      3L,
      list(h = "right", numfmt = "#,##0"),
      nm
    )
  }
})

test_that("export_topline() stripes alternate body rows (TY-03)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  r <- ty_q1_rows

  for (nm in names(designs)) {
    wb <- ty_q1_call(designs[[nm]], out)
    for (k in seq_along(r$body)) {
      want <- if (k %% 2L == 0L) hs_stripe else "none"
      for (col in 1:3) {
        expect_identical(
          hs_style_at(wb, "Topline", r$body[[k]], col)$fill,
          want,
          label = paste0(nm, ": body row ", k, ", column ", col)
        )
      }
    }
    for (col in 1:3) {
      expect_identical(
        hs_style_at(wb, "Topline", r$total, col)$fill,
        "none",
        label = paste0(nm, ": Total row, column ", col)
      )
    }
  }
})

# Asserts the thin box-grey outline of one table, from row `first` to row
# `last`, over columns 1 to `n_cols`.
expect_ty_box <- function(wb, first, last, n_cols, label) {
  for (col in seq_len(n_cols)) {
    expect_identical(
      hs_style_at(wb, "Topline", first, col)$top,
      hs_box,
      label = paste0(label, ": box top, column ", col)
    )
    expect_identical(
      hs_style_at(wb, "Topline", last, col)$bottom,
      hs_box,
      label = paste0(label, ": box bottom, column ", col)
    )
  }
  for (row in seq.int(first, last)) {
    expect_identical(
      hs_style_at(wb, "Topline", row, 1L)$left,
      hs_box,
      label = paste0(label, ": box left, row ", row)
    )
    expect_identical(
      hs_style_at(wb, "Topline", row, n_cols)$right,
      hs_box,
      label = paste0(label, ": box right, row ", row)
    )
  }
}

# Asserts the column B edge from row `first` to row `last`, and that no other
# cell of rows `rows` in columns 1 to `n_cols` holds a left medium border.
expect_ty_edge <- function(wb, first, last, rows, n_cols, label) {
  for (row in rows) {
    for (col in seq_len(n_cols)) {
      left <- hs_style_at(wb, "Topline", row, col)$left
      if (col == 2L && row >= first && row <= last) {
        expect_identical(left, hs_edge, label = paste0(label, ": B", row))
      } else {
        expect_false(
          startsWith(left, "medium"),
          label = paste0(label, ": no edge at ", col, ",", row)
        )
      }
    }
  }
}

test_that("export_topline() boxes the block and edges column B (TY-04)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  r <- ty_q1_rows

  for (nm in names(designs)) {
    wb <- ty_q1_call(designs[[nm]], out)
    expect_ty_box(wb, r$title, r$total, 3L, nm)
    expect_ty_edge(wb, r$heading, r$total, r$title:r$total, 3L, nm)
  }
})

test_that("export_topline() styles the SATA block (TY-05)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- ty_write(
      note_design(designs[[nm]]),
      out,
      vars = c(sata_a, sata_b, sata_c)
    )
    col_a <- topline_col_a(out)
    expect_identical(
      col_a,
      c(
        "Which of the following apply to you?",
        "Item",
        "Option A",
        "Option B",
        "Option C"
      ),
      label = paste0(nm, ": no Total row")
    )

    expect_hs_style(wb, "Topline", 1L, 1L, ty_title, nm)
    for (k in 1:3) {
      want <- if (k %% 2L == 0L) hs_stripe else "none"
      for (col in 1:3) {
        expect_identical(
          hs_style_at(wb, "Topline", 2L + k, col)$fill,
          want,
          label = paste0(nm, ": item row ", k, ", column ", col)
        )
      }
    }
    expect_ty_box(wb, 1L, 5L, 3L, nm)
    expect_ty_edge(wb, 2L, 5L, 1:5, 3L, nm)
  }
})

test_that("export_topline() styles the battery block (TY-06)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  universe <- "Rated by all adults."
  labels <- c("Item one", "Item two", "Item three")

  for (nm in names(designs)) {
    d <- surveycore::set_universe(
      note_design(designs[[nm]]),
      bat_1 = universe,
      bat_2 = universe,
      bat_3 = universe
    )
    wb <- ty_write(d, out, vars = c(bat_1, bat_2, bat_3))
    col_a <- topline_col_a(out)
    expect_identical(col_a[[2L]], universe, label = paste0(nm, ": base note"))

    # The preface and its base note stand alone, with no border.
    expect_hs_style(wb, "Topline", 1L, 1L, ty_title, nm)
    expect_hs_style(wb, "Topline", 2L, 1L, ty_note, nm)
    none <- list(top = "none", bottom = "none", left = "none", right = "none")
    for (row in 1:2) {
      for (col in 1:3) {
        expect_hs_style(wb, "Topline", row, col, none, paste(nm, "preface"))
      }
    }

    items <- ty_item_rows(out, labels)
    for (label in labels) {
      it <- items[[label]]
      lbl <- paste0(nm, ", ", label)
      expect_hs_style(wb, "Topline", it$item, 1L, ty_item_heading, lbl)
      expect_true(
        paste0("A", it$item, ":C", it$item) %in% hs_merges(wb, "Topline"),
        label = paste0(lbl, ": merged")
      )
      expect_ty_box(wb, it$item, it$total, 3L, lbl)
      expect_ty_edge(wb, it$heading, it$total, it$item:it$total, 3L, lbl)
    }
  }
})

test_that("export_topline() sets column A to 44 and data columns to 10 (TY-07)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- note_design(designs[[nm]])
    wb <- ty_write(d, out, vars = q1, show_n = TRUE)
    expect_identical(
      hs_widths(wb, "Topline"),
      c(44L, 10L, 10L),
      label = paste0(nm, ": show_n = TRUE")
    )
    wb <- ty_write(d, out, vars = q1, show_n = FALSE)
    expect_identical(
      hs_widths(wb, "Topline"),
      c(44L, 10L),
      label = paste0(nm, ": show_n = FALSE")
    )
  }
})

test_that("export_topline() sizes the title row from its text and no other row (TY-08)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  long_label <- paste(
    "Thinking about the past twelve months, how strongly do you agree or",
    "disagree that the services in your local area have met the needs of",
    "your household?"
  )
  expect_gt(nchar(long_label), 140L)
  r <- ty_q1_rows

  for (nm in names(designs)) {
    d <- surveycore::set_var_label(note_design(designs[[nm]]), q1 = long_label)
    wb <- ty_write(
      d,
      out,
      vars = q1,
      show_eff_n = TRUE,
      base_notes = c(q1 = "Base: all adults")
    )
    col_a <- topline_col_a(out)
    expect_identical(col_a[[r$title]], long_label, label = nm)
    block <- topline_block(out)
    expect_match(
      block$B[block$row == r$heading],
      "Eff N=",
      fixed = TRUE,
      label = nm
    )

    title_height <- expected_height(long_label, 64, 12, bold = TRUE)
    expect_gt(title_height, 21)
    expect_identical(
      hs_height(wb, "Topline", r$title),
      title_height,
      label = paste0(nm, ": title")
    )
    expect_identical(
      hs_height(wb, "Topline", r$note),
      18,
      label = paste0(nm, ": base note")
    )
    for (row in c(r$heading, r$body, r$total)) {
      expect_identical(
        hs_height(wb, "Topline", row),
        NA_real_,
        label = paste0(nm, ": row ", row, " stores no height")
      )
    }
  }
})

test_that("export_topline() styles the collection path (TY-09)", {
  skip_if_not_installed("surveycore")
  universe <- "Asked of all adults."
  coll <- cover_collection(
    surveycore::set_universe(make_all_designs(seed = 42)$taylor, q1 = universe),
    surveycore::set_universe(make_all_designs(seed = 7)$taylor, q1 = universe)
  )
  out <- withr::local_tempfile(fileext = ".xlsx")
  export_topline(coll, vars = q1, file_name = out)
  wb <- openxlsx2::wb_load(out)
  r <- ty_q1_rows

  heading <- openxlsx2::wb_to_df(
    out,
    sheet = "Topline",
    col_names = FALSE,
    rows = r$heading,
    cols = 1:4
  )
  expect_identical(as.character(heading[1L, 1L]), "Response")
  expect_identical(as.character(heading[1L, 2L]), "Total")
  expect_match(as.character(heading[1L, 3L]), "^w1")
  expect_match(as.character(heading[1L, 4L]), "^w2")

  for (col in 1:4) {
    expect_hs_style(wb, "Topline", r$heading, col, ty_heading, "collection")
  }
  for (col in 2:4) {
    expect_hs_style(
      wb,
      "Topline",
      r$heading,
      col,
      list(h = "center"),
      "collection"
    )
  }
  expect_identical(hs_height(wb, "Topline", r$heading), NA_real_)
  expect_identical(hs_widths(wb, "Topline"), c(44L, 10L, 10L, 10L))
  expect_ty_edge(
    wb,
    r$heading,
    r$total,
    r$title:r$total,
    4L,
    "collection"
  )
})

test_that("export_topline() sizes each battery item heading from its text (TY-11)", {
  skip_if_not_installed("surveycore")
  # Style only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  out <- withr::local_tempfile(fileext = ".xlsx")
  long_label <- paste(
    "How satisfied are you with the time it takes to get a reply when you",
    "contact the office by phone?"
  )
  expect_gt(nchar(long_label), 90L)
  labels <- c(long_label, "Item two", "Item three")

  for (nm in names(designs)) {
    d <- surveycore::set_var_label(
      note_design(designs[[nm]]),
      bat_1 = long_label
    )
    wb <- ty_write(d, out, vars = c(bat_1, bat_2, bat_3), show_n = TRUE)
    items <- ty_item_rows(out, labels)

    for (label in labels) {
      it <- items[[label]]
      lbl <- paste0(nm, ", ", label)
      want <- max(19, expected_height(label, 64, 11, bold = TRUE))
      expect_identical(
        hs_height(wb, "Topline", it$item),
        want,
        label = paste0(lbl, ": item heading")
      )
      for (row in c(it$heading, it$body, it$total)) {
        expect_identical(
          hs_height(wb, "Topline", row),
          NA_real_,
          label = paste0(lbl, ": row ", row, " stores no height")
        )
      }
    }
    expect_gt(hs_height(wb, "Topline", items[[long_label]]$item), 19)
  }
})
