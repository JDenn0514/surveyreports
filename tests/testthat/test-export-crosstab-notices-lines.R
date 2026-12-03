# 28. The withheld notices -----------------------------------------------------
# Continued from test-export-crosstab-notices.R.

test_that("export_crosstab() writes the withheld lines under each table at withheld_note = every (XW-10)", {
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

    write_gen_note(d, out, "every", c("q1", "q2"))
    for (sheet in c("q1", "q2")) {
      expect_identical(
        last_col_a(out, sheet),
        line,
        label = paste0(nm, ": the block ", sheet, " ends with the line")
      )
    }
    about <- about_sheet(out)
    expect_false(
      "Subgroups not shown" %in% about$A,
      label = paste0(nm, ": no withheld block on the About sheet")
    )
    # With no withheld block, the glossary entry is where the reader finds
    # the minimum (spec 3.15, gap 14).
    expect_identical(
      about_glossary(about)[["Why a column is missing"]],
      glossary_missing_text(gen_floor),
      label = paste0(nm, ": the entry states the minimum")
    )
    expect_false(
      about_holds(about, "listed above"),
      label = paste0(nm, ": no `listed above`")
    )

    # The SATA and battery routes end their blocks the same way.
    group_vars <- c("sata_a", "sata_b", "sata_c", "bat_1", "bat_2", "bat_3")
    write_gen_note(d, out, "every", group_vars)
    for (sheet in c("sata_a", "bat_1")) {
      expect_identical(
        last_col_a(out, sheet),
        line,
        label = paste0(nm, ": the block ", sheet, " ends with the line")
      )
    }

    # On the stacked sheet each block carries its own copy.
    write_gen_note(d, out, "every", c("q1", "q2"), layout = "stacked")
    expect_identical(
      sum(sheet_col_a(out, "Crosstab") %in% line),
      2L,
      label = paste0(nm, ": one line per stacked block")
    )
  }
})

test_that("export_crosstab() writes no withheld line at withheld_note = none (XW-11)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    fresh_path(out)
    expect_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, q2),
        banner = gen,
        file_name = out,
        min_eff_n = gen_floor,
        withheld_note = "none"
      )),
      class = "surveyreports_warning_subgroup_withheld"
    )

    for (sheet in openxlsx2::wb_load(out)$sheet_names) {
      expect_false(
        any(grepl("withheld", sheet_text(out, sheet), fixed = TRUE)),
        label = paste0(nm, ": no line on ", sheet)
      )
    }
    # The column is still withheld at "none".
    expect_false(
      "Female" %in% heading_cells(out, "q1"),
      label = paste0(nm, ": Female withheld")
    )
    # The glossary entry states the minimum, as at "every" (spec 3.15,
    # gap 14).
    about <- about_sheet(out)
    expect_identical(
      about_glossary(about)[["Why a column is missing"]],
      glossary_missing_text(gen_floor),
      label = paste0(nm, ": the entry states the minimum")
    )
    expect_false(
      about_holds(about, "listed above"),
      label = paste0(nm, ": no `listed above`")
    )
  }
})

test_that("export_crosstab() names an interaction whose every cell is withheld (XV-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    ref <- cross_oracle(d)
    male <- gen_oracle(d, "Male")$n_eff
    # Above every crossed cell and below Male, so the interaction empties
    # and the gen column group keeps Male.
    floor_n <- round((max(ref$n_eff) + male) / 2)
    expect_true(max(ref$n_eff) < floor_n && floor_n <= male, label = nm)

    w <- expect_warning(
      expect_warning(
        write_crossed_at(d, out, floor_n),
        class = "surveyreports_warning_subgroup_withheld"
      ),
      class = "surveyreports_warning_banner_all_withheld"
    )

    expect_match(
      conditionMessage(w),
      "gen × reg",
      fixed = TRUE,
      label = paste0(nm, ": names the interaction")
    )
    expect_false(
      "Gender × Region" %in% spanner_cells(out, "q1"),
      label = paste0(nm, ": no interaction spanner")
    )
    expect_true(
      "Male" %in% heading_cells(out, "q1"),
      label = paste0(nm, ": Male kept")
    )
  }
})

test_that("export_crosstab() lists a withheld crossed cell on the About sheet (XW-07)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    ref <- cross_oracle(d)
    floor_n <- cross_floor(ref)
    below <- ref[ref$n_eff < floor_n, ]
    expected <- withheld_line(
      below$level,
      "gen × reg",
      below$n_eff,
      floor_n
    )

    suppressWarnings(
      write_crossed_at(d, out, floor_n),
      classes = "surveyreports_warning_subgroup_withheld"
    )

    lines <- about_withheld(out)
    expect_true(
      all(expected %in% lines),
      label = paste0(nm, ": each crossed cell is listed")
    )
    expect_true(
      any(grepl("(gen)", lines, fixed = TRUE)),
      label = paste0(nm, ": the banner level is listed too")
    )
    # Each line sits in column B with `Not shown` in column A, on every line
    # and not on the first only (spec 3.14, gap 9c).
    rows <- about_withheld_rows(out)
    expect_identical(
      rows$A,
      rep("Not shown", length(lines)),
      label = paste0(nm, ": Not shown on every line")
    )
    expect_identical(rows$B, lines, label = paste0(nm, ": the lines in B"))
    expect_gt(nrow(rows), 1L, label = paste0(nm, ": more than one line"))
  }
})

test_that("export_crosstab() writes None when the floor withholds nothing (XA-06)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- guard_design(designs[[nm]])

    expect_no_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = group,
        file_name = out,
        min_eff_n = 10
      ))
    )

    about <- about_sheet(out)
    expect_true(
      "Subgroups not shown" %in% about$A,
      label = paste0(nm, ": the block")
    )
    expect_identical(
      about$B[about$A %in% "Minimum effective sample size"],
      "10",
      label = paste0(nm, ": the minimum")
    )
    expect_identical(about_withheld(out), "None", label = paste0(nm, ": None"))
    # One row, `Not shown` in column A beside `None` in column B (spec 3.14).
    rows <- about_withheld_rows(out)
    expect_identical(
      rows$A,
      "Not shown",
      label = paste0(nm, ": Not shown beside None")
    )
    expect_identical(rows$B, "None", label = paste0(nm, ": one None row"))
  }
})

test_that("export_crosstab() states the minimum in the glossary at every withheld_note value (XA-05b)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The XA-05 call at three withheld_note values, then a fractional floor.
  cases <- list(
    list(min_eff_n = 50, note = "once", shown = "50"),
    list(min_eff_n = 50, note = "every", shown = "50"),
    list(min_eff_n = 50, note = "none", shown = "50"),
    list(min_eff_n = 12.5, note = "every", shown = "12.5")
  )

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])

    for (case in cases) {
      lbl <- paste0(
        nm,
        ", min_eff_n = ",
        case$shown,
        ", withheld_note = ",
        case$note
      )
      fresh_path(out)

      # The test-spec row says a floor of 50 withholds nothing. On this
      # fixture it withholds `B` (effective N 47.7), and on twophase every
      # `group` level. The entry text does not depend on that, so the two
      # withholding warnings are absorbed here; XV-03 and XV-04 assert them.
      suppressWarnings(
        xt_shared(crosstab_quiet(
          d,
          vars = q1,
          banner = group,
          file_name = out,
          min_eff_n = case$min_eff_n,
          withheld_note = case$note
        )),
        classes = c(
          "surveyreports_warning_subgroup_withheld",
          "surveyreports_warning_banner_all_withheld"
        )
      )

      about <- about_sheet(out)
      entry <- about_glossary(about)[["Why a column is missing"]]
      expect_identical(
        entry,
        glossary_missing_text(case$min_eff_n),
        label = paste0(lbl, ": the entry text")
      )
      expect_match(
        entry,
        paste0(
          "The minimum for this workbook is an effective sample size of ",
          case$shown,
          "."
        ),
        fixed = TRUE,
        label = paste0(lbl, ": the minimum as a number")
      )
      expect_false(
        about_holds(about, "listed above"),
        label = paste0(lbl, ": no `listed above`")
      )
      # Only "once" writes the withheld block, so under "every" and "none"
      # the About sheet states the minimum in the entry alone.
      expect_identical(
        "Subgroups not shown" %in% about$A,
        identical(case$note, "once"),
        label = paste0(lbl, ": the withheld block")
      )
    }
  }
})

test_that("export_crosstab() writes no withheld block at min_eff_n = 0 (XA-07)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- guard_design(designs[[nm]])

    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))

    about <- about_sheet(out)
    expect_false(
      "Subgroups not shown" %in% about$A,
      label = paste0(nm, ": no withheld block")
    )
    expect_true(
      "What these numbers mean" %in% about$A,
      label = paste0(nm, ": the glossary")
    )
  }
})

test_that("export_crosstab() writes the About header and block headings bold (XA-12)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  headings <- c("Subgroups not shown", "What these numbers mean")

  for (nm in names(designs)) {
    d <- surveycore::set_dataset_metadata(
      add_gen_fixture(designs[[nm]]),
      survey_name = "Test Survey",
      data_name = "Test Data v2",
      vendor = "Test Vendor",
      field_start = "2024-03-01",
      field_end = "2024-03-31",
      field_period = "Spring 2024"
    )

    suppressWarnings(
      write_gen_q1(d, out, gen_floor),
      classes = "surveyreports_warning_subgroup_withheld"
    )

    about <- about_sheet(out)
    # The survey block has content, so all three blocks are present.
    expect_identical(about$A[1:2], c("Key", "Survey"), label = nm)
    expect_true(all(headings %in% about$A), label = paste0(nm, ": blocks"))

    wb <- openxlsx2::wb_load(out)
    for (dims in c("A1", "B1")) {
      expect_true(
        cell_is_bold(wb, "About", dims),
        label = paste0(nm, ": ", dims, " is bold")
      )
    }
    for (h in headings) {
      expect_true(
        cell_is_bold(wb, "About", paste0("A", match(h, about$A))),
        label = paste0(nm, ": ", h, " is bold")
      )
    }
    min_row <- match("Minimum effective sample size", about$A)
    for (dims in paste0(c("A", "B"), min_row)) {
      expect_false(
        cell_is_bold(wb, "About", dims),
        label = paste0(nm, ": ", dims, " is not bold")
      )
    }
  }
})

test_that("export_crosstab() withholds every subgroup of a one-row design (XX-02)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- one_row_design(designs[[nm]])
    expect_identical(full_oracle(d), 1, label = paste0(nm, ": one row"))

    expect_warning(
      expect_warning(
        expect_warning(
          result <- suppressWarnings(
            xt_shared(crosstab_quiet(
              d,
              vars = q1,
              banner = group,
              file_name = out
            )),
            classes = "surveycore_warning_single_level"
          ),
          class = "surveyreports_warning_subgroup_withheld"
        ),
        class = "surveyreports_warning_banner_all_withheld"
      ),
      class = "surveyreports_warning_full_sample_below_min"
    )

    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(file.exists(out), label = paste0(nm, ": file exists"))
    expect_false(
      any(c("A", "B", "C") %in% heading_cells(out, "q1")),
      label = paste0(nm, ": no group column")
    )
  }
})

test_that("export_crosstab() writes no column and no entry for an unused factor level (XX-06)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- guard_design(designs[[nm]])
    d@data$fb <- factor(
      rep(c("Low", "Medium", "High"), length.out = nrow(d@data)),
      levels = c("Low", "Medium", "High", "Unused")
    )
    d <- surveycore::set_var_label(d, fb = "Factor banner")

    # A floor of 10 withholds a level with no rows if one reaches the floor.
    expect_no_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = fb,
        file_name = out,
        min_eff_n = 10
      ))
    )

    expect_false(
      "Unused" %in% heading_cells(out, "q1"),
      label = paste0(nm, ": no column")
    )
    expect_identical(about_withheld(out), "None", label = paste0(nm, ": None"))
    expect_false(
      any(grepl("Unused", sheet_text(out, "About"), fixed = TRUE)),
      label = paste0(nm, ": no entry")
    )
  }
})

test_that("export_crosstab() never mentions an unobserved value label (XX-07)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- surveycore::set_val_labels(
      add_gen_fixture(designs[[nm]]),
      gen = c(Male = 1, Female = 2, Other = 3)
    )

    expect_no_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = gen,
        file_name = out,
        min_eff_n = 10
      ))
    )

    for (sheet in openxlsx2::wb_load(out)$sheet_names) {
      expect_false(
        any(grepl("Other", sheet_text(out, sheet), fixed = TRUE)),
        label = paste0(nm, ": no mention on ", sheet)
      )
    }
    expect_identical(about_withheld(out), "None", label = paste0(nm, ": None"))
  }
})

test_that("export_crosstab() withholds one unlabelled code as a missing label (XX-08)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    d@data$gen <- c(rep(1, 150), rep(2, 30), rep(3, 20))
    d <- suppressWarnings(
      surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2)),
      classes = "surveycore_warning_missing_labels"
    )
    ref <- suppressWarnings(
      surveycore::get_effective_n(d, group = gen),
      classes = c(
        "surveycore_warning_small_cell",
        "surveycore_warning_nonprob_srs_fallback"
      )
    )
    unlabelled <- ref[is.na(ref$gen), ]
    # Its true unweighted count: the code-3 rows the design tabulates.
    tabulated <- if (nm == "twophase") d@data$in_phase2 else TRUE
    expect_identical(
      unlabelled$n,
      sum(d@data$gen == 3 & tabulated),
      label = paste0(nm, ": the true count")
    )

    w <- expect_warning(
      write_gen_q1(d, out, gen_floor),
      class = "surveyreports_warning_subgroup_withheld"
    )

    line <- paste0(
      "[no value label] (gen) withheld: effective sample size ",
      formatC(unlabelled$n_eff, format = "f", digits = 1L),
      ", below the minimum of ",
      gen_floor,
      "."
    )
    expect_true(line %in% about_withheld(out), label = paste0(nm, ": About"))
    expect_match(conditionMessage(w), line, fixed = TRUE, label = nm)
    expect_false(
      any(grepl("\"3\"", about_withheld(out), fixed = TRUE)),
      label = paste0(nm, ": not named as code 3")
    )
  }
})

test_that("export_crosstab() skips a self-banner column for its own variable (XX-09)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    d <- guard_design(designs[[nm]])

    expect_no_warning(
      xt_shared(crosstab_quiet(
        d,
        vars = c(q1, q2),
        banner = q1,
        file_name = out,
        min_eff_n = 10
      ))
    )

    expect_false(
      "Question one" %in% spanner_cells(out, "q1"),
      label = paste0(nm, ": skipped for q1")
    )
    expect_true(
      "Question one" %in% spanner_cells(out, "q2"),
      label = paste0(nm, ": kept for q2")
    )
  }
})
