# 27. Banner headings and the all-NA drop --------------------------------------
# A banner spanner reads the column's variable label, an interaction spanner
# reads the labels of its parts, and a crossed heading reads value labels
# (spec 3.8). The banner label checks of spec 3.7 run on the surviving banner
# columns. A variable with no non-missing value leaves the output at step 15
# of spec 3.11, with one warning that names every dropped variable, or an
# error when no variable is left (spec 3.17, spec 3.18).

test_that("export_crosstab() writes the variable label as the banner spanner (XH-01)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_gen_fixture(designs[[nm]])

    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0
    ))

    spanners <- spanner_cells(out, "q1")
    expect_true("Gender" %in% spanners, label = paste0(nm, ": Gender spanner"))
    expect_false("gen" %in% spanners, label = paste0(nm, ": no gen spanner"))
  }
})

test_that("export_crosstab() falls back to the column name for an unlabelled banner (XH-02)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_nolab_fixture(guard_design(designs[[nm]]))

    expect_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = nolab,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_missing_variable_label"
    )

    expect_true(
      "nolab" %in% spanner_cells(out, "q1"),
      label = paste0(nm, ": nolab spanner")
    )
  }
})

test_that("export_crosstab() names an unlabelled banner column in the missing-label warning (XV-06)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_nolab_fixture(guard_design(designs[[nm]]))

    w <- expect_warning(
      result <- xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = nolab,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_missing_variable_label"
    )

    msg <- conditionMessage(w)
    expect_match(msg, "nolab", fixed = TRUE, label = paste0(nm, ": nolab"))
    expect_no_match(msg, "q1", fixed = TRUE, label = paste0(nm, ": no q1"))
    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
  }

  d <- add_nolab_fixture(guard_design(designs$taylor))
  expect_snapshot(
    export_crosstab(
      d,
      vars = q1,
      banner = nolab,
      file_name = out,
      min_eff_n = 0
    )
  )
})

test_that("export_crosstab() writes value labels in a crossed heading (XH-04)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))

    write_gen_reg_crossed(d, out)

    headings <- heading_cells(out, "q1")
    expect_true(
      "Male \u00d7 North" %in% headings,
      label = paste0(nm, ": Male x North heading")
    )
    expect_false(
      "1 \u00d7 1" %in% headings,
      label = paste0(nm, ": no 1 x 1 heading")
    )
  }
})

test_that("export_crosstab() writes both variable labels on an interaction spanner (XH-03)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))

    write_gen_reg_crossed(d, out)

    spanners <- spanner_cells(out, "q1")
    expect_true(
      "Gender \u00d7 Region" %in% spanners,
      label = paste0(nm, ": Gender x Region spanner")
    )
    expect_false(
      "gen \u00d7 reg" %in% spanners,
      label = paste0(nm, ": no gen x reg spanner")
    )
  }
})

test_that("export_crosstab() keeps the factor level order in crossed headings (XH-05)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  expected <- paste(
    rep(c("Low", "Medium", "High"), times = 2L),
    rep(c("North", "South"), each = 3L),
    sep = " \u00d7 "
  )

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_reg_fixture(add_lik_fixture(guard_design(designs[[nm]])))

    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = c(lik, reg),
      interactions = list(c("lik", "reg")),
      file_name = out,
      min_eff_n = 0
    ))

    headings <- heading_cells(out, "q1")
    crossed <- headings[grepl("\u00d7", headings, fixed = TRUE)]
    expect_identical(crossed, expected, label = paste0(nm, ": crossed order"))
  }
})

test_that("export_crosstab() keeps the code order of a labelled banner in crossed headings (XH-05a)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  # The order an alphabetical sort of the labels writes. It must not appear.
  alphabetical <- c(
    "Male \u00d7 North",
    "Female \u00d7 South",
    "Male \u00d7 South"
  )

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    expect_true(is.numeric(d@data$gen), label = paste0(nm, ": gen is codes"))
    expected <- crossed_code_order(d)
    expect_identical(
      expected,
      c("Male \u00d7 North", "Male \u00d7 South", "Female \u00d7 South"),
      label = paste0(nm, ": expected order")
    )

    write_gen_reg_crossed(d, out)

    headings <- heading_cells(out, "q1")
    expect_identical(
      headings[headings %in% c("Male", "Female")],
      c("Male", "Female"),
      label = paste0(nm, ": Gender group order")
    )
    crossed <- headings[grepl("\u00d7", headings, fixed = TRUE)]
    expect_identical(crossed, expected, label = paste0(nm, ": crossed order"))
    expect_false(
      identical(crossed, alphabetical),
      label = paste0(nm, ": not alphabetical")
    )
    expect_false(
      "Female \u00d7 North" %in% headings,
      label = paste0(nm, ": no empty crossed cell")
    )

    # The cells under a moved heading hold that subgroup's estimates. Male x
    # South is second in code order and third in alphabetical order.
    d@data$cross <- paste(
      c("Male", "Female")[d@data$gen],
      c("North", "South")[d@data$reg],
      sep = " \u00d7 "
    )
    ref <- suppressWarnings(
      surveycore::get_freqs(d, q1, group = cross),
      classes = c(
        "surveycore_warning_small_cell",
        "surveycore_warning_nonprob_srs_fallback"
      )
    )
    ref <- ref[as.character(ref$cross) == "Male \u00d7 South", ]
    expect_gt(nrow(ref), 0L, label = paste0(nm, ": oracle rows"))
    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    j <- match("Male \u00d7 South", as.character(unlist(rows[h, ])))
    labels_a <- as.character(rows[[1L]])
    for (val in as.character(ref$q1)) {
      i <- which(labels_a == val & seq_along(labels_a) > h)
      expect_identical(length(i), 1L, label = paste0(nm, ": row ", val))
      expect_equal(
        cell_pct(rows[[j]][[i]]),
        round(100 * ref$pct[as.character(ref$q1) == val], 1L),
        tolerance = 1e-10,
        label = paste0(nm, ": Male x South cell for ", val)
      )
    }
  }

  # A value label whose code holds no row (the XX-07 fixture) adds no crossed
  # column and no withheld line, at a floor that withholds a real cell.
  for (nm in names(designs)) {
    d <- add_reg_fixture(
      surveycore::set_val_labels(
        add_gen_fixture(designs[[nm]]),
        gen = c(Male = 1, Female = 2, Other = 3)
      )
    )

    fresh_path(out)
    suppressWarnings(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = c(gen, reg),
        interactions = list(c("gen", "reg")),
        file_name = out,
        min_eff_n = gen_floor
      )),
      classes = "surveyreports_warning_subgroup_withheld"
    )

    headings <- heading_cells(out, "q1")
    crossed <- headings[grepl("\u00d7", headings, fixed = TRUE)]
    expect_false(
      any(grepl("Other", crossed, fixed = TRUE)),
      label = paste0(nm, ": no Other crossed column")
    )
    expect_false(
      any(grepl("Female \u00d7 North", headings, fixed = TRUE)),
      label = paste0(nm, ": no empty crossed column")
    )
    about <- about_sheet(out)
    withheld <- about$B[about$A %in% "Not shown"]
    expect_false(
      any(grepl("Other", withheld, fixed = TRUE)),
      label = paste0(nm, ": no Other withheld line")
    )
    expect_false(
      any(grepl("Female \u00d7 North", withheld, fixed = TRUE)),
      label = paste0(nm, ": no empty-cell withheld line")
    )
    expect_true(
      any(grepl("Female \u00d7 South", withheld, fixed = TRUE)),
      label = paste0(nm, ": the real small cell is withheld")
    )
  }
})

test_that("export_crosstab() keeps the factor level order of a banner (XH-06)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  lik_levels <- c("Low", "Medium", "High")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_lik_fixture(guard_design(designs[[nm]]))

    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = lik,
      file_name = out,
      min_eff_n = 0
    ))

    headings <- heading_cells(out, "q1")
    expect_identical(
      headings[headings %in% lik_levels],
      lik_levels,
      label = paste0(nm, ": heading order")
    )
  }
})

test_that("export_crosstab() names a sheet tab by the variable name (XH-07)", {
  skip_if_not_installed("surveycore")
  # Sheet layout only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  long_label <- paste(
    "How much do you agree or disagree with the statement",
    "about the local council?"
  )

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_var_label(
      guard_design(designs[[nm]]),
      q1 = long_label
    )

    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      layout = "per_question",
      min_eff_n = 0
    ))

    expect_identical(data_sheets(out), "q1", label = paste0(nm, ": sheets"))
  }
})

test_that("export_crosstab() rejects a banner value label on two codes (XE-04)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_duplicate_label(designs[[nm]])

    err <- expect_error(
      xt_shared(crosstab_quiet(d, vars = q1, banner = gen, file_name = out)),
      class = "surveyreports_error_duplicate_value_label"
    )

    msg <- conditionMessage(err)
    expect_match(msg, "\\bgen\\b", label = paste0(nm, ": names gen"))
    expect_match(msg, "Female", fixed = TRUE, label = paste0(nm, ": Female"))
    expect_false(file.exists(out), label = paste0(nm, ": no file"))
  }

  d <- add_duplicate_label(designs$taylor)
  expect_snapshot(
    error = TRUE,
    export_crosstab(d, vars = q1, banner = gen, file_name = out)
  )
})

test_that("export_crosstab() rejects a banner with two unlabelled codes (XE-05)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_unlabelled_codes(designs[[nm]])

    err <- expect_error(
      xt_shared(crosstab_quiet(d, vars = q1, banner = gen, file_name = out)),
      class = "surveyreports_error_multiple_unlabelled_codes"
    )

    msg <- conditionMessage(err)
    expect_match(msg, "\\bgen\\b", label = paste0(nm, ": names gen"))
    expect_match(msg, "\\b2\\b", label = paste0(nm, ": code 2"))
    expect_match(msg, "\\b3\\b", label = paste0(nm, ": code 3"))
    expect_false(file.exists(out), label = paste0(nm, ": no file"))
  }

  d <- add_unlabelled_codes(designs$taylor)
  expect_snapshot(
    error = TRUE,
    export_crosstab(d, vars = q1, banner = gen, file_name = out)
  )
})

test_that("export_crosstab() drops an all-NA variable (XX-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    fresh_path(ref)
    lbl <- paste0("export_crosstab(), ", nm)
    d <- guard_design(designs[[nm]])

    w <- expect_warning(
      result <- xt_shared(crosstab_quiet(
        d,
        vars = c(q1, all_na_var),
        banner = group,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_all_na_dropped"
    )
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = ref,
      min_eff_n = 0
    ))

    expect_identical(result, out, label = paste0(lbl, ": the path"))
    expect_match(
      conditionMessage(w),
      "all_na_var",
      fixed = TRUE,
      label = paste0(lbl, ": names all_na_var")
    )
    expect_identical(data_sheets(out), "q1", label = paste0(lbl, ": sheets"))
    expect_identical(
      sheet_rows(out, "q1"),
      sheet_rows(ref, "q1"),
      label = paste0(lbl, ": the q1 block as with vars = q1")
    )
  }
})

test_that("export_crosstab() names every dropped all-NA variable in one warning (XV-14)", {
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
        result <- xt_shared(crosstab_quiet(
          d,
          vars = c(q1, all_na_var, q2, all_na_2),
          banner = group,
          file_name = out,
          min_eff_n = 0
        )),
        class = "surveyreports_warning_all_na_dropped"
      ),
      class = "surveyreports_warning_missing_variable_label"
    )

    msg_na <- conditionMessage(w_na)
    first <- regexpr("all_na_var", msg_na, fixed = TRUE)
    second <- regexpr("all_na_2", msg_na, fixed = TRUE)
    expect_true(first > 0L, label = paste0(nm, ": names all_na_var"))
    expect_true(second > first, label = paste0(nm, ": all_na_2 after"))
    expect_no_match(msg_na, "q1", fixed = TRUE, label = paste0(nm, ": no q1"))
    expect_no_match(msg_na, "q2", fixed = TRUE, label = paste0(nm, ": no q2"))

    msg_label <- conditionMessage(w_label)
    expect_match(
      msg_label,
      "q1",
      fixed = TRUE,
      label = paste0(nm, ": label q1")
    )
    expect_match(
      msg_label,
      "q2",
      fixed = TRUE,
      label = paste0(nm, ": label q2")
    )
    expect_no_match(
      msg_label,
      "all_na",
      fixed = TRUE,
      label = paste0(nm, ": the label warning names no dropped variable")
    )

    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_identical(
      openxlsx2::wb_load(out)$sheet_names,
      c("About", "q1", "q2"),
      label = paste0(nm, ": sheets")
    )
  }

  d <- designs$taylor
  d@data$all_na_2 <- NA_character_
  expect_snapshot(
    export_crosstab(
      d,
      vars = c(q1, all_na_var, q2, all_na_2),
      banner = group,
      file_name = out,
      min_eff_n = 0
    )
  )
})

test_that("export_crosstab() aborts when every variable is all-NA (XE-16)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- add_gen_fixture(designs[[nm]])
    d@data$all_na_2 <- NA_character_

    expect_no_warning(
      err <- expect_error(
        xt_shared(crosstab_quiet(
          d,
          vars = c(all_na_var, all_na_2),
          banner = gen,
          file_name = out,
          min_eff_n = 0
        )),
        class = "surveyreports_error_vars_all_na"
      )
    )

    msg <- conditionMessage(err)
    expect_match(msg, "all_na_var", fixed = TRUE, label = paste0(nm, ": var"))
    expect_match(msg, "all_na_2", fixed = TRUE, label = paste0(nm, ": var 2"))
    expect_false(
      inherits(err, "surveyreports_error_vars_all_dropped"),
      label = paste0(nm, ": not the role guard class")
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file"))

    # The second call, at the default floor: Female falls below it, but the
    # abort at step 15 comes before any withholding warning (spec 3.11).
    fresh_path(out)
    expect_no_warning(
      expect_error(
        xt_shared(crosstab_quiet(
          d,
          vars = c(all_na_var, all_na_2),
          banner = gen,
          file_name = out
        )),
        class = "surveyreports_error_vars_all_na"
      )
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file, default"))
  }

  d <- add_gen_fixture(designs$taylor)
  d@data$all_na_2 <- NA_character_
  expect_snapshot(
    error = TRUE,
    export_crosstab(
      d,
      vars = c(all_na_var, all_na_2),
      banner = gen,
      file_name = out,
      min_eff_n = 0
    )
  )
})

test_that("export_crosstab() muffles the surveycore all-NA warning (XV-15)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_var_label(
      designs[[nm]],
      all_na_var = "No answers",
      q1 = "Question one",
      group = "Group"
    )

    expect_no_warning(
      w <- expect_warning(
        xt_shared(crosstab_quiet(
          d,
          vars = c(all_na_var, q1),
          banner = group,
          file_name = out,
          min_eff_n = 0
        )),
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

# The interaction helper is the third of the three frequency helpers that
# muffle the class (spec 2.3). XV-15 reaches the other two.
test_that("export_crosstab() muffles the surveycore all-NA warning on an interaction (XV-15)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_var_label(
      add_reg_fixture(add_gen_fixture(designs[[nm]])),
      all_na_var = "No answers"
    )

    expect_no_warning(
      w <- expect_warning(
        xt_shared(crosstab_quiet(
          d,
          vars = c(all_na_var, q1),
          banner = c(gen, reg),
          interactions = list(c("gen", "reg")),
          file_name = out,
          min_eff_n = 0
        )),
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
    expect_identical(data_sheets(out), "q1", label = paste0(nm, ": sheets"))
  }
})

test_that("export_crosstab() keeps a group whose other items survive (XX-14)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  sata_preface <- "Which of the following apply to you?"
  bat_preface <- "Please rate the following items:"

  for (nm in names(designs)) {
    fresh_path(out)
    lbl <- paste0("export_crosstab(), ", nm)
    d <- set_all_na(cover_design(designs[[nm]]), c("sata_a", "bat_1"))

    w <- expect_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3),
        banner = group,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_all_na_dropped"
    )

    msg <- conditionMessage(w)
    first <- regexpr("sata_a", msg, fixed = TRUE)
    second <- regexpr("bat_1", msg, fixed = TRUE)
    expect_true(first > 0L, label = paste0(lbl, ": names sata_a"))
    expect_true(second > first, label = paste0(lbl, ": bat_1 after sata_a"))
    expect_identical(
      data_sheets(out),
      c("q1", "sata_b", "bat_2"),
      label = paste0(lbl, ": sheets")
    )

    sata_a_col <- sheet_col_a(out, "sata_b")
    expect_identical(
      sata_a_col[[1L]],
      sata_preface,
      label = paste0(lbl, ": SATA")
    )
    expect_true(
      all(c("sata_b", "sata_c") %in% sata_a_col),
      label = paste0(lbl, ": SATA items")
    )
    bat_a_col <- sheet_col_a(out, "bat_2")
    expect_identical(
      bat_a_col[[1L]],
      bat_preface,
      label = paste0(lbl, ": battery")
    )
    expect_true(
      all(c("bat_2", "bat_3") %in% bat_a_col),
      label = paste0(lbl, ": battery items")
    )
    for (sheet in c("sata_b", "bat_2")) {
      expect_false(
        any(c("sata_a", "bat_1") %in% sheet_text(out, sheet)),
        label = paste0(lbl, ": no dropped item on ", sheet)
      )
    }

    fresh_path(out)
    d <- set_all_na(d, "bat_2")

    w <- expect_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3),
        banner = group,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_all_na_dropped"
    )

    msg <- conditionMessage(w)
    first <- regexpr("bat_1", msg, fixed = TRUE)
    second <- regexpr("bat_2", msg, fixed = TRUE)
    expect_true(first > 0L, label = paste0(lbl, ": names bat_1"))
    expect_true(second > first, label = paste0(lbl, ": bat_2 after bat_1"))
    expect_identical(
      data_sheets(out),
      c("q1", "sata_b", "bat_3"),
      label = paste0(lbl, ": sheets, bat_2 dropped too")
    )
    bat_a_col <- sheet_col_a(out, "bat_3")
    expect_identical(
      bat_a_col[[1L]],
      bat_preface,
      label = paste0(lbl, ": bat_3")
    )
    expect_true("bat_3" %in% bat_a_col, label = paste0(lbl, ": bat_3 item"))
    expect_false(
      any(c("bat_1", "bat_2") %in% sheet_text(out, "bat_3")),
      label = paste0(lbl, ": no dropped battery item")
    )
  }
})

test_that("export_crosstab() drops a group whose every item is all-NA (XX-15)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    lbl <- paste0("export_crosstab(), ", nm)
    d <- set_all_na(cover_design(designs[[nm]]), c("bat_1", "bat_2", "bat_3"))

    w <- expect_warning(
      result <- xt_shared(crosstab_quiet(
        d,
        vars = c(q1, bat_1, bat_2, bat_3),
        banner = group,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_all_na_dropped"
    )

    pos <- vapply(
      c("bat_1", "bat_2", "bat_3"),
      function(v) as.integer(regexpr(v, conditionMessage(w), fixed = TRUE)),
      integer(1L)
    )
    expect_true(all(pos > 0L), label = paste0(lbl, ": names every item"))
    expect_false(is.unsorted(pos), label = paste0(lbl, ": input order"))
    expect_identical(result, out, label = paste0(lbl, ": the path"))
    expect_identical(data_sheets(out), "q1", label = paste0(lbl, ": sheets"))
  }
})

test_that("export_crosstab() drops a variable all-NA inside the domain only (XX-16)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    lbl <- paste0("export_crosstab(), ", nm)
    d <- add_dom_na(add_gen_fixture(designs[[nm]]))
    d_dom <- d
    d_dom@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d_dom@data$group == "A"

    fresh_path(out)
    w <- expect_warning(
      xt_shared(crosstab_quiet(
        d_dom,
        vars = c(q1, dom_na),
        banner = gen,
        file_name = out,
        min_eff_n = 0
      )),
      class = "surveyreports_warning_all_na_dropped"
    )
    expect_match(
      conditionMessage(w),
      "dom_na",
      fixed = TRUE,
      label = paste0(lbl, ": names dom_na")
    )
    expect_identical(data_sheets(out), "q1", label = paste0(lbl, ": domain"))

    fresh_path(out)
    expect_no_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, dom_na),
        banner = gen,
        file_name = out,
        min_eff_n = 0
      ))
    )
    expect_identical(
      data_sheets(out),
      c("q1", "dom_na"),
      label = paste0(lbl, ": no domain")
    )
  }
})
