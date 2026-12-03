# 26. min_eff_n withholding ----------------------------------------------------
# One floor replaces the two suppression modes. A banner level whose
# effective N is strictly below min_eff_n loses its column: its heading, its
# cells and its share of the spanner. min_eff_n = 0 withholds nothing
# (spec 3.5). min_eff_n is validated at step 8 of spec 3.11.

test_that("export_crosstab() rejects an invalid min_eff_n before writing (XE-11)", {
  skip_if_not_installed("surveycore")
  d <- add_gen_fixture(make_all_designs(seed = 42)$taylor)
  out <- withr::local_tempfile(fileext = ".xlsx")
  bad <- list(-5, NA, Inf, c(50, 100), "100")

  for (i in seq_along(bad)) {
    expect_error(
      export_crosstab(
        d,
        vars = q1,
        banner = gen,
        file_name = out,
        min_eff_n = bad[[i]]
      ),
      class = "surveyreports_error_invalid_min_eff_n",
      label = paste0("input ", i)
    )
    expect_false(file.exists(out), label = paste0("input ", i, ": no file"))
  }

  expect_snapshot(
    error = TRUE,
    export_crosstab(d, vars = q1, banner = gen, file_name = out, min_eff_n = -5)
  )
})

test_that("export_crosstab() drops a below-floor level's heading and cells (XW-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    expect_warning(
      result <- write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))

    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    headings <- as.character(unlist(rows[h, ]))
    expect_false("Female" %in% headings, label = paste0(nm, ": no heading"))
    expect_true("Male" %in% headings, label = paste0(nm, ": Male heading"))

    # The sheet ends at the last heading, so no Female cell survives to the
    # right of it.
    expect_identical(
      ncol(rows),
      max(which(!is.na(headings))),
      label = paste0(nm, ": no cell beyond the headings")
    )
  }
})

test_that("export_crosstab() leaves the surviving column unchanged (XW-02)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )
    write_gen_q1(d, ref, 0)

    male <- column_cells(out, "q1", "Male")
    expect_gt(length(male), 1L)
    expect_identical(
      male,
      column_cells(ref, "q1", "Male"),
      label = paste0(nm, ": Male cells")
    )
  }
})

test_that("export_crosstab() shrinks the spanner of a withheld level (XW-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )
    write_gen_q1(d, ref, 0)

    expect_identical(spanner_width(out, "q1"), 1L, label = paste0(nm, ": 1"))
    expect_identical(spanner_width(ref, "q1"), 2L, label = paste0(nm, ": 2"))
  }
})

test_that("export_crosstab() withholds nothing at min_eff_n = 0 (XW-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    expect_no_warning(write_gen_q1(d, out, 0))

    headings <- heading_cells(out, "q1")
    expect_true(
      all(c("Male", "Female") %in% headings),
      label = paste0(nm, ": both headings")
    )
    expect_false(
      any(is.na(column_cells(out, "q1", "Female"))),
      label = paste0(nm, ": Female cells")
    )
  }
})

test_that("export_crosstab() tests the floor on effective N, not raw N (XW-05)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    female <- gen_oracle(d, "Female")
    # A floor between Female's effective N and its raw n: a raw-N test keeps
    # the column, and the effective-N test withholds it.
    floor_n <- (female$n + female$n_eff) / 2
    expect_true(female$n >= floor_n, label = paste0(nm, ": raw n clears"))
    expect_true(female$n_eff < floor_n, label = paste0(nm, ": n_eff fails"))

    expect_warning(
      write_gen_q1(d, out, floor_n),
      class = "surveyreports_warning_subgroup_withheld"
    )

    headings <- heading_cells(out, "q1")
    expect_false("Female" %in% headings, label = paste0(nm, ": withheld"))
    expect_true("Male" %in% headings, label = paste0(nm, ": Male kept"))
  }
})

test_that("export_crosstab() removes a withheld column, not blanks it (XW-12)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  ref <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )
    write_gen_q1(d, ref, 0)

    expect_identical(
      ncol(sheet_rows(out, "q1")),
      ncol(sheet_rows(ref, "q1")) - 1L,
      label = paste0(nm, ": sheet width")
    )
    expect_identical(
      sum(!is.na(heading_cells(out, "q1"))),
      sum(!is.na(heading_cells(ref, "q1"))) - 1L,
      label = paste0(nm, ": heading count")
    )
  }
})

test_that("export_crosstab() keeps a level whose effective N equals min_eff_n (XW-13)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    at_floor <- gen_oracle(d, "Female")$n_eff

    expect_no_warning(write_gen_q1(d, out, at_floor))

    expect_true(
      "Female" %in% heading_cells(out, "q1"),
      label = paste0(nm, ": Female heading")
    )
    expect_false(
      any(is.na(column_cells(out, "q1", "Female"))),
      label = paste0(nm, ": Female cells")
    )
    cells <- as.character(unlist(sheet_rows(out, "q1")))
    expect_false(
      any(grepl("suppressed", cells, fixed = TRUE)),
      label = paste0(nm, ": no withheld line")
    )
  }
})

test_that("export_crosstab() withholds a below-floor column from SATA and battery blocks", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    if (file.exists(out)) {
      file.remove(out)
    }
    d <- add_gen_fixture(designs[[nm]])

    expect_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(sata_a, sata_b, sata_c, bat_1, bat_2, bat_3),
        banner = gen,
        file_name = out,
        min_eff_n = gen_floor,
        withheld_note = "every"
      )),
      class = "surveyreports_warning_subgroup_withheld"
    )

    for (sheet in c("sata_a", "bat_1")) {
      lbl <- paste(nm, sheet)
      headings <- heading_cells(out, sheet, label = "Item")
      expect_false("Female" %in% headings, label = paste(lbl, "Female"))
      expect_true("Male" %in% headings, label = paste(lbl, "Male"))
      expect_false("N" %in% headings, label = paste(lbl, "N"))
      expect_true(
        any(grepl("Female", sheet_col_a(out, sheet), fixed = TRUE)),
        label = paste(lbl, "the withheld line")
      )
    }
  }
})
