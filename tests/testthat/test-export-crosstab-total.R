# 35. The Total column, missing data and the block row order -------------------
# The Total column takes the heading `total_label`. Its NULL default reads
# `Full Sample`, and `Total` on a domain-restricted design. Its spanner cell
# is empty, and show_total = FALSE removes the group (spec 3.9). na.rm = FALSE
# adds a `na_label` response row and a `na_label` banner level, which faces
# the floor like any other (spec 3.13). Expected cell strings are built here
# from surveycore::get_freqs() and round(), not with the package formatters.

test_that("export_crosstab() heads the Total column with total_label (XH-08)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    # The default reads `Full Sample` only while the design carries no domain
    # column.
    expect_false(
      surveycore::SURVEYCORE_DOMAIN_COL %in% names(d@data),
      label = paste0(nm, ": no domain column")
    )

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))
    heading <- heading_cells(out, "q1")
    expect_identical(
      heading[[2L]],
      "Full Sample",
      label = paste0(nm, ": default")
    )
    expect_false("Total" %in% heading, label = paste0(nm, ": no Total heading"))

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0,
      total_label = "General Population"
    ))
    heading <- heading_cells(out, "q1")
    expect_identical(
      heading[[2L]],
      "General Population",
      label = paste0(nm, ": supplied label")
    )
    expect_false(
      any(c("Full Sample", "Total") %in% heading),
      label = paste0(nm, ": no default heading")
    )
  }
})

test_that("export_crosstab() heads the Total column `Total` on a restricted design (XH-08a)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    # The two calls differ in the domain column alone.
    fresh_path(out)
    xt_shared(crosstab_quiet(
      add_domain(d),
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0
    ))
    restricted <- heading_cells(out, "q1")

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0
    ))
    full <- heading_cells(out, "q1")

    expect_identical(restricted[[2L]], "Total", label = paste0(nm, ": domain"))
    expect_false(
      "Full Sample" %in% restricted,
      label = paste0(nm, ": no Full Sample on the restricted design")
    )
    expect_identical(
      full[[2L]],
      "Full Sample",
      label = paste0(nm, ": no domain")
    )
    expect_false(
      "Total" %in% full,
      label = paste0(nm, ": no Total on the unrestricted design")
    )
  }
})

test_that("export_crosstab() uses a supplied total_label on a restricted design (XH-08b)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_domain(add_gen_fixture(designs[[nm]]))
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0,
      total_label = "Registered Voters"
    ))
    heading <- heading_cells(out, "q1")
    expect_identical(
      heading[[2L]],
      "Registered Voters",
      label = paste0(nm, ": the supplied label")
    )
    expect_false(
      any(c("Total", "Full Sample") %in% heading),
      label = paste0(nm, ": neither default")
    )
  }
})

test_that("export_crosstab() leaves the Total column's spanner cell empty (XH-09)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0,
      show_total = TRUE
    ))
    heading <- heading_cells(out, "q1")
    spanner <- spanner_cells(out, "q1")
    expect_identical(
      heading[[2L]],
      "Full Sample",
      label = paste0(nm, ": heading")
    )
    expect_true(
      is.na(spanner[[2L]]) || !nzchar(spanner[[2L]]),
      label = paste0(nm, ": the spanner cell is empty")
    )
    # The banner spanner still reads its label, so the spanner row is there.
    expect_identical(spanner[[3L]], "Gender", label = paste0(nm, ": banner"))
    expect_false("Total" %in% spanner, label = paste0(nm, ": no Total spanner"))
  }
})

test_that("export_crosstab() show_total = FALSE removes the Total group, on the single-response route alone because the column groups reach the header writer unread (XH-09a)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The column groups are built before the block preamble, and the three
  # render routes pass them on unread, so the routes cannot differ here.
  # XM-14 covers SATA and battery where the routes do differ.
  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0,
      show_total = FALSE
    ))
    without <- heading_cells(out, "q1")
    spanner <- spanner_cells(out, "q1")

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0,
      show_total = TRUE
    ))
    with <- heading_cells(out, "q1")

    expect_false(
      any(c("Full Sample", "Total") %in% without),
      label = paste0(nm, ": no total heading")
    )
    # The first data column is the first banner level, so no group is the
    # total group, not even an empty one.
    expect_identical(
      without[[2L]],
      "Male",
      label = paste0(nm, ": first column")
    )
    expect_identical(spanner[[2L]], "Gender", label = paste0(nm, ": spanner"))
    expect_identical(
      sum(!is.na(without)),
      sum(!is.na(with)) - 1L,
      label = paste0(nm, ": one column fewer")
    )
  }
})

test_that("export_crosstab() na.rm = FALSE adds a `No answer` response row (XH-11)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_q1_missing(guard_design(designs[[nm]]))
    ref <- na_oracle(d)
    expect_true(
      "No answer" %in% ref$value,
      label = paste0(nm, ": the oracle holds a missing level")
    )

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0,
      na.rm = FALSE
    ))
    rows <- sheet_rows(out, "q1")
    kept_na <- estimate_rows(rows, heading_index(rows), 2L)

    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))
    rows <- sheet_rows(out, "q1")
    dropped_na <- estimate_rows(rows, heading_index(rows), 2L)

    labels <- as.character(kept_na[[1L]])
    expect_identical(labels, ref$value, label = paste0(nm, ": response rows"))
    expect_identical(
      labels[[length(labels)]],
      "No answer",
      label = paste0(nm, ": the last row")
    )
    expect_identical(
      nrow(kept_na),
      nrow(dropped_na) + 1L,
      label = paste0(nm, ": one row more than at na.rm = TRUE")
    )
    expect_false(
      "No answer" %in% as.character(dropped_na[[1L]]),
      label = paste0(nm, ": no missing row at na.rm = TRUE")
    )
  }
})

test_that("export_crosstab() na.rm = FALSE adds a `No answer` banner column (XH-12) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_na_fixture(designs[[nm]])
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen_na,
      file_name = out,
      min_eff_n = 0,
      na.rm = FALSE
    ))
    heading <- heading_cells(out, "q1")
    expect_identical(
      heading[!is.na(heading)],
      c("Response", "Full Sample", "Male", "Female", "No answer"),
      label = paste0(nm, ": headings")
    )

    # The missing-value column carries its own counts, from get_effective_n()
    # at na.rm = FALSE, so it has a row in the counts frame.
    counts <- suppressWarnings(
      surveycore::get_effective_n(d, group = gen_na, na.rm = FALSE),
      classes = oracle_classes
    )
    na_counts <- counts[is.na(counts$gen_na), ]
    j <- match("No answer", heading)
    cells <- ss_cells(out, col = j)
    expect_identical(
      cells$n,
      as.integer(na_counts$n),
      label = paste0(nm, ": n")
    )
    expect_equal(
      cells$n_eff,
      round(na_counts$n_eff, 1L),
      tolerance = 1e-10,
      label = paste0(nm, ": n_eff")
    )

    # Each estimate cell of the column equals get_freqs() at na.rm = FALSE.
    ref <- na_oracle(d, "gen_na")
    col_rows <- ref[ref$level == "No answer", ]
    rows <- sheet_rows(out, "q1")
    est <- estimate_rows(rows, heading_index(rows), 2L)
    for (r in seq_len(nrow(est))) {
      value <- as.character(est[[1L]][[r]])
      own <- col_rows[col_rows$value == value, ]
      expect_identical(
        as.character(est[[j]][[r]]),
        expected_pct(col_rows, own, 1L),
        label = paste0(nm, ": ", value, " in No answer")
      )
    }
  }
})

test_that("export_crosstab() na_label names the missing row and the missing column (XH-13)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_q1_missing(add_gen_na_fixture(designs[[nm]]))
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen_na,
      file_name = out,
      min_eff_n = 0,
      na.rm = FALSE,
      na_label = "Skipped"
    ))
    rows <- sheet_rows(out, "q1")
    heading <- heading_cells(out, "q1")
    est <- estimate_rows(rows, heading_index(rows), 2L)
    labels <- as.character(est[[1L]])

    expect_identical(
      labels[[length(labels)]],
      "Skipped",
      label = paste0(nm, ": the response row")
    )
    expect_identical(
      heading[[length(heading[!is.na(heading)])]],
      "Skipped",
      label = paste0(nm, ": the banner heading")
    )
    expect_false(
      "No answer" %in% sheet_text(out, "q1"),
      label = paste0(nm, ": no default label")
    )
  }
})

test_that("export_crosstab() withholds a missing-value banner column below the floor (XH-14)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_na_fixture(designs[[nm]])
    counts <- suppressWarnings(
      surveycore::get_effective_n(d, group = gen_na, na.rm = FALSE),
      classes = oracle_classes
    )
    na_eff <- counts$n_eff[is.na(counts$gen_na)]
    expect_lt(na_eff, 100, label = paste0(nm, ": the missing level is small"))

    fresh_path(out)
    # On twophase every gen_na level is below 100, so the banner-all warning
    # fires there too. Both classes are asserted elsewhere.
    suppressWarnings(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = gen_na,
        file_name = out,
        min_eff_n = 100,
        na.rm = FALSE
      )),
      classes = c(
        "surveyreports_warning_subgroup_withheld",
        "surveyreports_warning_banner_all_withheld"
      )
    )
    expect_false(
      "No answer" %in% heading_cells(out, "q1"),
      label = paste0(nm, ": the column is absent")
    )
    expect_true(
      withheld_line("No answer", "gen_na", na_eff, 100) %in%
        about_withheld(out),
      label = paste0(nm, ": the withheld list names it")
    )
  }
})

test_that("export_crosstab() writes a block with zero data columns (XX-13)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  floor_n <- 100

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    # The floor sits above every group level and at or below the full
    # sample, so the full-sample warning does not fire.
    group_eff <- suppressWarnings(
      surveycore::get_effective_n(d, group = group),
      classes = oracle_classes
    )
    expect_true(
      all(group_eff$n_eff < floor_n),
      label = paste0(nm, ": every level below")
    )
    expect_gte(full_counts_oracle(d)$n_eff, floor_n)

    fresh_path(out)
    # Exactly two warnings, both true. The outer expect_no_warning() fails
    # when a third arrives.
    expect_no_warning(
      expect_warning(
        expect_warning(
          result <- xt_shared(crosstab_quiet(
            d,
            vars = q1,
            banner = group,
            file_name = out,
            min_eff_n = floor_n,
            show_total = FALSE
          )),
          class = "surveyreports_warning_banner_all_withheld"
        ),
        class = "surveyreports_warning_subgroup_withheld"
      )
    )

    expect_identical(result, out, label = paste0(nm, ": the path"))
    expect_true(
      "q1" %in% openxlsx2::wb_load(out)$sheet_names,
      label = paste0(nm, ": the file opens")
    )

    rows <- sheet_rows(out, "q1")
    data_cells <- unlist(rows[, -1L, drop = FALSE])
    expect_true(
      all(is.na(data_cells) | !nzchar(as.character(data_cells))),
      label = paste0(nm, ": no data cell")
    )
    expect_identical(
      col_a_text(out, "q1"),
      c(
        "Question one",
        "",
        "Response",
        ss_labels,
        as.character(oracle_freqs(d, "q1")$q1)
      ),
      label = paste0(nm, ": column A")
    )
  }
})

test_that("export_crosstab() drops an all-NA variable under na.rm = FALSE (XX-17)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- set_all_na(guard_design(designs[[nm]]), "sata_a")
    d@data$all_na_2 <- NA_character_

    fresh_path(out)
    # all_na_var and all_na_2 carry no variable label. The missing-label
    # warning reads the frequency frame, so it names neither; it is not
    # under test here.
    cnd <- suppressWarnings(
      expect_warning(
        result <- xt_shared(crosstab_quiet(
          d,
          vars = c(q1, all_na_var, sata_a, sata_b, sata_c),
          banner = group,
          file_name = out,
          min_eff_n = 0,
          na.rm = FALSE
        )),
        class = "surveyreports_warning_all_na_dropped"
      ),
      classes = "surveyreports_warning_missing_variable_label"
    )
    expect_identical(result, out, label = paste0(nm, ": the path"))
    msg <- conditionMessage(cnd)
    expect_lt(
      regexpr("all_na_var", msg, fixed = TRUE),
      regexpr("sata_a", msg, fixed = TRUE),
      label = paste0(nm, ": all_na_var named before sata_a")
    )
    expect_identical(
      data_sheets(out),
      c("q1", "sata_b"),
      label = paste0(nm, ": sheets")
    )
    sata_a_col <- col_a_text(out, "sata_b")
    expect_true(
      all(c("Option B", "Option C") %in% sata_a_col),
      label = paste0(nm, ": the surviving items")
    )
    for (sheet in c("q1", "sata_b")) {
      text <- sheet_text(out, sheet)
      expect_false(
        any(c("all_na_var", "sata_a", "Option A") %in% text),
        label = paste0(nm, ", ", sheet, ": no dropped variable named")
      )
    }

    fresh_path(out)
    cnd <- suppressWarnings(
      expect_error(
        xt_shared(crosstab_quiet(
          d,
          vars = c(all_na_var, all_na_2),
          banner = group,
          file_name = out,
          min_eff_n = 0,
          na.rm = FALSE
        )),
        class = "surveyreports_error_vars_all_na"
      ),
      classes = "surveyreports_warning_missing_variable_label"
    )
    expect_false(
      inherits(cnd, "surveycore_error_all_na"),
      label = paste0(nm, ": no surveycore error")
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file"))
  }
})

test_that("export_crosstab() drops an all-NA variable under na.rm = FALSE with an interaction", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    fresh_path(out)
    suppressWarnings(
      expect_warning(
        xt_shared(crosstab_quiet(
          d,
          vars = c(q1, all_na_var),
          banner = c(gen, reg),
          interactions = list(c("gen", "reg")),
          file_name = out,
          min_eff_n = 0,
          na.rm = FALSE
        )),
        class = "surveyreports_warning_all_na_dropped"
      ),
      classes = "surveyreports_warning_missing_variable_label"
    )
    expect_identical(data_sheets(out), "q1", label = paste0(nm, ": sheets"))
  }
})

test_that("export_crosstab() writes the four glossary terms true of the workbook (XA-05)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    fresh_path(out)
    # The floor of 50 withholds `B` on taylor, replicate and nonprob, and
    # every `group` level on twophase. The glossary does not depend on that.
    suppressWarnings(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = group,
        file_name = out,
        min_eff_n = 50,
        variance = NULL
      )),
      classes = c(
        "surveyreports_warning_subgroup_withheld",
        "surveyreports_warning_banner_all_withheld"
      )
    )
    glossary <- about_glossary(about_sheet(out))
    expect_identical(
      glossary,
      c(
        "Unweighted sample size" = glossary_text$unweighted,
        "Effective sample size (ESS)" = glossary_text$ess,
        "Why a column is missing" = glossary_missing_text(50),
        "Percentages" = glossary_text$pct
      ),
      label = paste0(nm, ": the four terms and their texts")
    )
    expect_false(
      "Confidence intervals" %in% names(glossary),
      label = paste0(nm, ": no interval entry")
    )
  }
})

test_that("export_crosstab() flips the two conditional glossary terms (XA-05a)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0,
      variance = "ci"
    ))
    glossary <- about_glossary(about_sheet(out))
    expect_identical(
      glossary,
      c(
        "Unweighted sample size" = glossary_text$unweighted,
        "Effective sample size (ESS)" = glossary_text$ess,
        "Percentages" = glossary_text$pct,
        "Confidence intervals" = glossary_text$ci
      ),
      label = paste0(nm, ": the four terms and their texts")
    )
    expect_false(
      "Why a column is missing" %in% names(glossary),
      label = paste0(nm, ": no withholding entry")
    )
  }
})

test_that("export_crosstab() writes the block rows in order under sample_size_display = \"top\" (XR-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    female <- gen_oracle(d, "Female")
    expect_lt(female$n_eff, 50)
    expect_gte(gen_oracle(d, "Male")$n_eff, 50)

    write_row_order(d, out, "top")
    expect_identical(
      col_a_text(out, "q1"),
      c(
        "Question one",
        "Base: all adults",
        "Percentages; standard error in parentheses.",
        "",
        "Response",
        ss_labels,
        as.character(oracle_freqs(d, "q1")$q1),
        withheld_line("Female", "gen", female$n_eff, 50)
      ),
      label = paste0(nm, ": column A")
    )
  }
})

test_that("export_crosstab() writes the block rows in order under sample_size_display = \"bottom\" (XR-02)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    female <- gen_oracle(d, "Female")

    write_row_order(d, out, "bottom")
    expect_identical(
      col_a_text(out, "q1"),
      c(
        "Question one",
        "Base: all adults",
        "Percentages; standard error in parentheses.",
        "",
        "Response",
        as.character(oracle_freqs(d, "q1")$q1),
        ss_labels,
        withheld_line("Female", "gen", female$n_eff, 50)
      ),
      label = paste0(nm, ": column A")
    )
  }
})

test_that("export_crosstab() writes each Total-column estimate as get_freqs() rounds it (XN-06) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))
    ref <- oracle_freqs(d, "q1")
    n <- expect_column_matches(q1_block(out), "Full Sample", ref, nm)
    expect_identical(n, nrow(ref), label = paste0(nm, ": every value"))
  }
})

test_that("export_crosstab() writes each banner-column estimate as get_freqs() rounds it (XN-07) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    fresh_path(out)
    xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))
    ref <- suppressWarnings(
      surveycore::get_freqs(d, q1, group = group),
      classes = oracle_classes
    )
    blk <- q1_block(out)
    for (level in unique(as.character(ref$group))) {
      expect_column_matches(
        blk,
        level,
        ref[as.character(ref$group) == level, ],
        paste0(nm, ", ", level)
      )
    }
  }
})

test_that("export_crosstab() writes each interaction-cell estimate as get_freqs() rounds it (XN-08) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    write_crossed_at(d, out, 0)

    # The crossed grouping, built here from the codes and their labels.
    gen_lab <- c("Male", "Female")[d@data$gen]
    reg_lab <- c("North", "South")[d@data$reg]
    d@data$cross <- paste(gen_lab, reg_lab, sep = " × ")
    ref <- suppressWarnings(
      surveycore::get_freqs(d, q1, group = cross),
      classes = oracle_classes
    )
    blk <- q1_block(out)
    levels <- unique(as.character(ref$cross))
    expect_gt(length(levels), 0L)
    for (level in levels) {
      expect_column_matches(
        blk,
        level,
        ref[as.character(ref$cross) == level, ],
        paste0(nm, ", ", level)
      )
    }
  }
})

test_that("export_crosstab() takes its arguments in the order of spec 3.1", {
  expect_identical(
    names(formals(export_crosstab)),
    c(
      "design",
      "vars",
      "banner",
      "file_name",
      "layout",
      "interactions",
      "min_eff_n",
      "variance",
      "variance_display",
      "conf_level",
      "sample_size_display",
      "show_ess",
      "decimals",
      "show_total",
      "total_label",
      "na.rm",
      "na_label",
      "withheld_note",
      "base_notes"
    )
  )
  expect_null(formals(export_crosstab)$total_label)
  expect_true(formals(export_crosstab)$na.rm)
  expect_identical(formals(export_crosstab)$na_label, "No answer")
})

test_that("export_crosstab() aborts when an unlabelled banner code meets missing values under na.rm = FALSE (XE-17)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_unlabelled_with_missing(designs[[nm]])
    # The premise: in scope, the code and the missing values are both
    # observed, so get_effective_n() returns two NA levels.
    ref <- suppressWarnings(
      surveycore::get_effective_n(d, group = gen, na.rm = FALSE),
      classes = oracle_classes
    )
    expect_identical(sum(is.na(ref$gen)), 2L, label = paste0(nm, ": premise"))

    fresh_path(out)
    expect_error(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = gen,
        file_name = out,
        min_eff_n = 0,
        na.rm = FALSE
      )),
      class = "surveyreports_error_multiple_unlabelled_codes"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file"))

    # An interaction part is a banner column, so the same check covers it.
    expect_error(
      xt_shared(crosstab_quiet(
        add_reg_fixture(d),
        vars = q1,
        banner = c(gen, reg),
        interactions = list(c("gen", "reg")),
        file_name = out,
        min_eff_n = 0,
        na.rm = FALSE
      )),
      class = "surveyreports_error_multiple_unlabelled_codes"
    )
    expect_false(file.exists(out), label = paste0(nm, ": no file, crossed"))
  }

  d <- add_unlabelled_with_missing(designs$taylor)
  expect_snapshot(
    error = TRUE,
    export_crosstab(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0,
      na.rm = FALSE
    )
  )
})

test_that("export_crosstab() keeps an unlabelled banner code as its own column under na.rm = TRUE", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_unlabelled_with_missing(designs[[nm]])
    ref <- suppressWarnings(
      surveycore::get_effective_n(d, group = gen),
      classes = oracle_classes
    )
    # Under na.rm = TRUE the one NA level is the unlabelled code.
    unlabelled <- ref[is.na(ref$gen), ]
    expect_identical(nrow(unlabelled), 1L, label = paste0(nm, ": one NA"))

    fresh_path(out)
    result <- xt_shared(crosstab_quiet(
      d,
      vars = q1,
      banner = gen,
      file_name = out,
      min_eff_n = 0
    ))
    expect_identical(result, out, label = paste0(nm, ": the path"))

    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    heading <- as.character(unlist(rows[h, ]))
    expect_identical(
      heading[2:4],
      c("Full Sample", "Male", "Female"),
      label = paste0(nm, ": labelled columns")
    )
    # The fifth column is the unlabelled code: its heading is blank and its
    # unweighted count is the code's own count.
    expect_true(is.na(heading[[5L]]), label = paste0(nm, ": blank heading"))
    expect_identical(
      as.integer(rows[[5L]][[h + 1L]]),
      as.integer(unlabelled$n),
      label = paste0(nm, ": the code's count")
    )
  }
})
