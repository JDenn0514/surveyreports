# 28. The withheld notices -----------------------------------------------------
# The floor reaches the crossed cells of an interaction. Three warnings report
# what the floor did, after the all-NA drop, and `withheld_note` decides where
# the withheld lines are written: on the About sheet, under each table, or
# nowhere (spec 3.5, spec 3.11, spec 3.14, spec 3.18).

test_that("export_crosstab() withholds a crossed cell below the floor (XW-06)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    ref <- cross_oracle(d)
    floor_n <- cross_floor(ref)
    below <- ref$level[ref$n_eff < floor_n]
    above <- ref$level[ref$n_eff >= floor_n]
    expect_gt(length(below), 0L, label = paste0(nm, ": a cell below"))
    expect_gt(length(above), 0L, label = paste0(nm, ": a cell above"))

    suppressWarnings(
      write_crossed_at(d, out, floor_n),
      classes = "surveyreports_warning_subgroup_withheld"
    )

    headings <- heading_cells(out, "q1")
    expect_false(
      any(below %in% headings),
      label = paste0(nm, ": no below-floor crossed heading")
    )
    expect_true(
      all(above %in% headings),
      label = paste0(nm, ": every surviving crossed heading")
    )
  }
})

test_that("export_crosstab() names the subgroup, banner and effective N in each line (XW-08)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    female <- gen_oracle(d, "Female")
    expected <- withheld_line("Female", "gen", female$n_eff, gen_floor)

    w <- expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )

    lines <- about_withheld(out)
    expect_identical(lines, expected, label = paste0(nm, ": the About line"))
    expect_match(
      conditionMessage(w),
      expected,
      fixed = TRUE,
      label = paste0(nm, ": the warning line")
    )
    for (text in c(lines, conditionMessage(w))) {
      expect_no_match(
        text,
        paste0("\\b", female$n, "\\b"),
        label = paste0(nm, ": no raw N")
      )
    }
  }
})

test_that("export_crosstab() warns once per call for withheld subgroups (XV-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    female <- gen_oracle(d, "Female")

    for (note in c("once", "every", "none")) {
      lbl <- paste0(nm, ", withheld_note = ", note)
      fresh_path(out)
      w <- expect_warning(
        result <- xt_shared(crosstab_quiet(
          d,
          vars = q1,
          banner = gen,
          file_name = out,
          min_eff_n = gen_floor,
          withheld_note = note
        )),
        class = "surveyreports_warning_subgroup_withheld"
      )
      msg <- conditionMessage(w)
      expect_match(msg, "\"Female\" (gen)", fixed = TRUE, label = lbl)
      expect_match(
        msg,
        formatC(female$n_eff, format = "f", digits = 1L),
        fixed = TRUE,
        label = paste0(lbl, ": effective N")
      )
      expect_identical(result, out, label = paste0(lbl, ": the path"))
      expect_true(file.exists(out), label = paste0(lbl, ": file exists"))

      fresh_path(out)
      msgs <- testthat::capture_warnings(
        xt_shared(crosstab_quiet(
          d,
          vars = q1,
          banner = gen,
          file_name = out,
          min_eff_n = gen_floor,
          withheld_note = note
        ))
      )
      expect_length(msgs, 1L)
    }
  }

  expect_snapshot(
    export_crosstab(
      add_gen_fixture(designs$taylor),
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = gen_floor
    )
  )
})

test_that("export_crosstab() warns when every level of a banner is withheld (XV-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    male <- gen_oracle(d, "Male")$n_eff
    full <- full_oracle(d)
    # Above every gen level and below the full sample, so the full-sample
    # warning is not due.
    floor_n <- round((male + full) / 2)
    expect_true(male < floor_n && floor_n <= full, label = nm)

    w <- expect_warning(
      expect_warning(
        result <- write_gen_q1(d, out, floor_n),
        class = "surveyreports_warning_subgroup_withheld"
      ),
      class = "surveyreports_warning_banner_all_withheld"
    )

    expect_match(conditionMessage(w), "gen", fixed = TRUE, label = nm)
    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    headings <- heading_cells(out, "q1")
    expect_true("Full Sample" %in% headings, label = paste0(nm, ": Total kept"))
    expect_false(
      any(c("Male", "Female") %in% headings),
      label = paste0(nm, ": no gen column")
    )
    expect_false(
      "Gender" %in% spanner_cells(out, "q1"),
      label = paste0(nm, ": no gen spanner")
    )
  }

  d <- add_gen_fixture(designs$taylor)
  floor_n <- round((gen_oracle(d, "Male")$n_eff + full_oracle(d)) / 2)
  expect_snapshot(
    export_crosstab(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = floor_n
    )
  )
})

test_that("export_crosstab() warns when the full sample is below the floor (XV-05)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    floor_n <- ceiling(full_oracle(d)) + 1

    w <- expect_warning(
      expect_warning(
        expect_warning(
          result <- write_gen_q1(d, out, floor_n),
          class = "surveyreports_warning_subgroup_withheld"
        ),
        class = "surveyreports_warning_banner_all_withheld"
      ),
      class = "surveyreports_warning_full_sample_below_min"
    )
    write_gen_q1(d, ref, 0)

    expect_match(
      conditionMessage(w),
      formatC(full_oracle(d), format = "f", digits = 1L),
      fixed = TRUE,
      label = paste0(nm, ": the full-sample effective N")
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
    # Nothing is removed for the full sample: its column is written in full.
    total <- column_cells(out, "q1", "Full Sample")
    expect_gt(length(total), 1L)
    expect_identical(
      total,
      column_cells(ref, "q1", "Full Sample"),
      label = paste0(nm, ": the Total column")
    )

    fresh_path(out)
    msgs <- testthat::capture_warnings(write_gen_q1(d, out, floor_n))
    expect_identical(
      sum(grepl("full sample", msgs, fixed = TRUE)),
      1L,
      label = paste0(nm, ": one full-sample warning")
    )
  }

  d <- add_gen_fixture(designs$taylor)
  expect_snapshot(
    export_crosstab(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = ceiling(full_oracle(d)) + 1
    )
  )
})

test_that("export_crosstab() raises the seven warnings in the order of spec 3.11 (XV-11)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  expected <- paste0(
    "surveyreports_warning_",
    c(
      "role_dropped",
      "unknown_role",
      "missing_variable_label",
      "all_na_dropped",
      "subgroup_withheld",
      "banner_all_withheld",
      "full_sample_below_min"
    )
  )

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_var_extra(
      add_nolab_fixture(guard_design(designs[[nm]])),
      q2 = list(role = "free_text"),
      q1 = list(role = "banana")
    )
    # A floor above the full sample, so all three withholding warnings fire.
    expect_lt(full_oracle(d), 1000, label = nm)

    msgs <- testthat::capture_warnings(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, q2, all_na_var),
        banner = nolab,
        file_name = out,
        min_eff_n = 1000
      ))
    )

    classes <- vapply(msgs, warning_class_of, character(1L), USE.NAMES = FALSE)
    expect_identical(classes, expected, label = paste0(nm, ": the order"))
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
  }
})

test_that("export_crosstab() raises no condition of the renamed class (XV-10)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  # Built in two parts, so a search of the tree for the old class finds no
  # use of it (spec VIII).
  old_class <- paste0("surveyreports_warning_subgroup_", "suppressed")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    w <- expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )

    expect_false(inherits(w, old_class), label = paste0(nm, ": not the old"))
  }
})

test_that("export_crosstab() raises no warning when every subgroup clears the floor (XV-12)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    # No column carries a role, and every group level clears a floor of 10.
    d <- guard_design(designs[[nm]])

    expect_no_warning(
      result <- xt_shared(crosstab_quiet(
        d,
        vars = c(q1, q2),
        banner = group,
        file_name = out,
        min_eff_n = 10
      ))
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
  }
})

test_that("export_crosstab() lets no surveycore small-cell warning through (XV-13)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    # Female holds 20 rows, or fewer on twophase, so its effective N is
    # below 30, the raw-N threshold of surveycore's small-cell warning.
    expect_lt(gen_oracle(d, "Female")$n_eff, 30, label = nm)

    expect_no_warning(
      write_gen_q1(d, out, 0),
      class = "surveycore_warning_small_cell"
    )
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
  }
})

test_that("export_crosstab() writes the withheld lines once, on the About sheet (XW-09)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    line <- withheld_line(
      "Female",
      "gen",
      gen_oracle(d, "Female")$n_eff,
      gen_floor
    )

    write_gen_note(d, out, "once", c("q1", "q2"))

    expect_identical(about_withheld(out), line, label = paste0(nm, ": About"))
    for (sheet in c("q1", "q2")) {
      expect_false(
        any(grepl("withheld", sheet_text(out, sheet), fixed = TRUE)),
        label = paste0(nm, ": no line under ", sheet)
      )
    }
  }
})
