# 29. Label columns and sample sizes -------------------------------------------
# A block has one label column, `Response` or `Item`, or two for a battery,
# `Item` then `Response`. Two sample-size rows, `Unweighted sample size` and
# `Effective sample size`, sit under the heading row by default, below the
# estimates under sample_size_display = "bottom", and nowhere under "none".
# They replace the per-response N column (spec 3.4, spec 3.16).

test_that("export_crosstab() renders a SATA block and a battery block in their own shapes (XD-01)", {
  skip_if_not_installed("surveycore")
  # Row layout only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  sata <- c("sata_a", "sata_b", "sata_c")
  bat <- c("bat_1", "bat_2", "bat_3")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    shape <- list()
    for (vars in list(sata, bat)) {
      fresh_path(out)
      xt_shared(crosstab_quiet(
        d,
        vars = tidyselect::all_of(vars),
        banner = gen,
        file_name = out,
        min_eff_n = 0
      ))
      rows <- sheet_rows(out, vars[[1L]])
      h <- heading_index(rows, "Item")
      heading <- as.character(unlist(rows[h, ]))
      first_col <- match("Full Sample", heading)
      shape[[vars[[1L]]]] <- list(
        labels = heading[seq_len(first_col - 1L)],
        n_rows = nrow(estimate_rows(rows, h, first_col))
      )
    }

    expect_identical(shape$sata_a$labels, "Item", label = paste0(nm, ": SATA"))
    expect_identical(shape$sata_a$n_rows, 3L, label = paste0(nm, ": SATA rows"))
    expect_identical(
      shape$bat_1$labels,
      c("Item", "Response"),
      label = paste0(nm, ": battery")
    )
    expect_identical(
      shape$bat_1$n_rows,
      sum(vapply(bat, function(v) n_values(d, v), integer(1L))),
      label = paste0(nm, ": battery rows")
    )
    expect_gt(shape$bat_1$n_rows, shape$sata_a$n_rows)
  }
})

test_that("export_crosstab() writes the two sample-size rows under the heading row (XS-01)", {
  skip_if_not_installed("surveycore")
  # Row layout only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    xt_shared(crosstab_quiet(
      guard_design(designs[[nm]]),
      vars = q1,
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))

    col_a <- sheet_col_a(out, "q1")
    h <- match("Response", col_a)
    expect_identical(col_a[h + 1:2], ss_labels, label = nm)
  }
})

test_that("export_crosstab() rejects the removed arguments as unused (XE-07)", {
  skip_if_not_installed("surveycore")
  d <- guard_design(make_all_designs(seed = 42)$taylor)
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_error(
    export_crosstab(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      pub_type = "external"
    ),
    "unused argument"
  )
  expect_error(
    export_crosstab(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      show_n = FALSE
    ),
    "unused argument"
  )
  expect_error(
    export_crosstab(
      d,
      vars = q1,
      banner = group,
      file_name = out,
      show_eff_n = TRUE
    ),
    "unused argument"
  )
  expect_false(file.exists(out))
})

test_that("export_crosstab() writes both sample-size rows italic and one point smaller (XS-02)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    write_group_q1(designs[[nm]], out)
    col_a <- sheet_col_a(out, "q1")
    h <- match("Response", col_a)
    wb <- openxlsx2::wb_load(out)

    # The estimate cell: the Total column of the first response row.
    estimate <- cell_font(
      wb,
      "q1",
      openxlsx2::wb_dims(rows = h + 3L, cols = 2L)
    )
    expect_false(estimate$italic, label = paste0(nm, ": estimate not italic"))

    # The label cell and the four data cells (Total, A, B, C) of each row.
    for (row in h + 1:2) {
      for (col in 1:5) {
        font <- cell_font(wb, "q1", openxlsx2::wb_dims(rows = row, cols = col))
        lbl <- paste0(nm, ": row ", row, ", column ", col)
        expect_true(font$italic, label = paste(lbl, "italic"))
        expect_equal(font$size, estimate$size - 1, label = paste(lbl, "size"))
      }
    }
  }
})

test_that("export_crosstab() matches the subgroup counts to surveycore (XS-03)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    write_group_q1(d, out)
    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    heading <- as.character(unlist(rows[h, ]))
    ref <- suppressWarnings(
      surveycore::get_effective_n(d, group = group),
      classes = oracle_classes
    )

    for (level in c("A", "B", "C")) {
      j <- match(level, heading)
      k <- match(level, as.character(ref$group))
      lbl <- paste0(nm, ": ", level)
      expect_identical(
        as.integer(rows[[j]][[h + 1L]]),
        as.integer(ref$n[[k]]),
        label = paste(lbl, "n")
      )
      expect_equal(
        as.numeric(rows[[j]][[h + 2L]]),
        round(ref$n_eff[[k]], 1L),
        tolerance = 1e-8,
        label = paste(lbl, "n_eff")
      )
    }
  }
})

test_that("export_crosstab() writes the full sample's counts in the Total column (XS-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    write_group_q1(d, out, show_total = TRUE)
    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    j <- match("Full Sample", as.character(unlist(rows[h, ])))
    ref <- suppressWarnings(
      surveycore::get_effective_n(d),
      classes = oracle_classes
    )

    expect_identical(
      as.integer(rows[[j]][[h + 1L]]),
      as.integer(ref$n[[1L]]),
      label = paste0(nm, ": n")
    )
    expect_equal(
      as.numeric(rows[[j]][[h + 2L]]),
      round(ref$n_eff[[1L]], 1L),
      tolerance = 1e-8,
      label = paste0(nm, ": n_eff")
    )
  }
})

test_that("export_crosstab() drops only the effective row under show_ess = FALSE (XS-05)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    write_group_q1(designs[[nm]], out, show_ess = FALSE)
    col_a <- sheet_col_a(out, "q1")
    h <- match("Response", col_a)

    expect_identical(col_a[[h + 1L]], ss_labels[[1L]], label = nm)
    expect_false(ss_labels[[2L]] %in% col_a, label = nm)
  }
})

test_that("export_crosstab() moves both rows below the estimates under \"bottom\" (XS-06)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    fresh_path(out)
    # Female is withheld, so the block ends with a withheld line, the
    # footnote the two rows must precede.
    suppressWarnings(
      xt_shared(crosstab_quiet(
        d,
        vars = q1,
        banner = gen,
        file_name = out,
        min_eff_n = gen_floor,
        withheld_note = "every",
        sample_size_display = "bottom"
      )),
      classes = "surveyreports_warning_subgroup_withheld"
    )

    col_a <- sheet_col_a(out, "q1")
    h <- match("Response", col_a)
    ss_at <- match(ss_labels, col_a)
    value_at <- match(as.character(oracle_freqs(d, "q1")[[1L]]), col_a)
    withheld_at <- which(grepl("withheld", col_a, fixed = TRUE))

    expect_false(anyNA(value_at), label = paste0(nm, ": every value"))
    expect_true(all(value_at > h), label = paste0(nm, ": values"))
    expect_identical(ss_at[[2L]], ss_at[[1L]] + 1L, label = nm)
    expect_true(ss_at[[1L]] > max(value_at), label = paste0(nm, ": below"))
    expect_identical(length(withheld_at), 1L, label = paste0(nm, ": line"))
    expect_true(withheld_at > ss_at[[2L]], label = paste0(nm, ": footnote"))
    expect_false(
      any(col_a[seq_len(max(value_at))] %in% ss_labels),
      label = paste0(nm, ": none above")
    )
  }
})

test_that("export_crosstab() writes no sample-size row under \"none\" (XS-07)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    write_group_q1(designs[[nm]], out, sample_size_display = "none")
    cells <- sheet_text(out, "q1")

    expect_true("Response" %in% cells, label = paste0(nm, ": the block"))
    expect_false(any(ss_labels %in% cells), label = nm)
  }
})

test_that("export_crosstab() writes no N column on any block shape (XS-08)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  sheets <- c(q1 = "Response", sata_a = "Item", bat_1 = "Item")

  for (nm in names(designs)) {
    fresh_path(out)
    xt_shared(crosstab_quiet(
      guard_design(designs[[nm]]),
      vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3),
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))

    for (sheet in names(sheets)) {
      heading <- heading_cells(out, sheet, label = sheets[[sheet]])
      heading <- heading[!is.na(heading)]
      lbl <- paste0(nm, ": ", sheet)
      expect_false("N" %in% heading, label = paste(lbl, "no N"))
      expect_identical(heading[[length(heading)]], "C", label = lbl)
    }
  }
})

test_that("export_crosstab() counts the design's rows, not the variable's answers (XS-09)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    d@data$q1[1:60] <- NA_character_
    expect_identical(sum(is.na(d@data$q1)), 60L)
    write_group_q1(d, out)

    rows <- sheet_rows(out, "q1")
    h <- heading_index(rows)
    heading <- as.character(unlist(rows[h, ]))
    cell_n <- as.integer(rows[[match("Full Sample", heading)]][[h + 1L]])

    # The design's in-scope rows: the phase-2 rows on the twophase design.
    in_scope <- if (nm == "twophase") d@data$in_phase2 else TRUE
    expect_identical(
      cell_n,
      as.integer(sum(rep_len(in_scope, nrow(d@data)))),
      label = paste0(nm, ": in-scope rows")
    )
    # The response rows count the answered rows only, so they total less.
    answered <- sum(oracle_freqs(d, "q1")$n)
    expect_lt(answered, cell_n, label = paste0(nm, ": response rows"))

    # A subgroup cell ignores the variable as well.
    ref <- suppressWarnings(
      surveycore::get_effective_n(d, group = group),
      classes = oracle_classes
    )
    expect_identical(
      as.integer(rows[[match("A", heading)]][[h + 1L]]),
      as.integer(ref$n[as.character(ref$group) == "A"]),
      label = paste0(nm, ": subgroup A")
    )
  }
})

test_that("export_crosstab() leaves the second label column blank on battery sample-size rows (XS-10)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    xt_shared(crosstab_quiet(
      guard_design(designs[[nm]]),
      vars = c(bat_1, bat_2, bat_3),
      banner = group,
      file_name = out,
      min_eff_n = 0
    ))

    rows <- sheet_rows(out, "bat_1")
    at <- match(ss_labels, as.character(rows[[1L]]))
    expect_false(anyNA(at), label = paste0(nm, ": both rows"))
    expect_true(all(is.na(rows[[2L]][at])), label = paste0(nm, ": blank"))
    expect_false(anyNA(rows[[3L]][at]), label = paste0(nm, ": counts"))
  }
})

# 30. Sheet properties ---------------------------------------------------------
# The single route writes no `Total` row of `100%` cells (spec 3.9). The
# column widths, the wraps, the heading row height and the freeze pane are
# fixed by the arguments, never by the cell text (spec 3.16).

test_that("export_crosstab() writes no 100% cell on any sheet (XH-10)", {
  skip_if_not_installed("surveycore")
  # Text only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    for (layout in c("per_question", "stacked")) {
      fresh_path(out)
      xt_shared(crosstab_quiet(
        guard_design(designs[[nm]]),
        vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3),
        banner = group,
        file_name = out,
        min_eff_n = 0,
        layout = layout
      ))

      for (sheet in data_sheets(out)) {
        lbl <- paste0(nm, ", ", layout, ": ", sheet)
        expect_true(
          "Response" %in%
            sheet_text(out, sheet) ||
            "Item" %in% sheet_text(out, sheet),
          label = paste(lbl, "a block")
        )
        expect_false("100%" %in% sheet_text(out, sheet), label = lbl)
      }
    }
  }
})

test_that("export_crosstab() sets the label and data column widths (XB-01)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  bat <- c("bat_1", "bat_2", "bat_3")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    write_gen_vars(d, out, "q1")
    n_cols <- block_width(out, "q1")
    expect_identical(n_cols, 4L, label = paste0(nm, ": Response, Total, 2"))
    expect_identical(
      col_widths(out, "q1")[seq_len(n_cols)],
      c(44L, rep(12L, n_cols - 1L)),
      label = paste0(nm, ": q1")
    )

    write_gen_vars(d, out, bat)
    n_cols <- block_width(out, "bat_1", "Item")
    expect_identical(n_cols, 5L, label = paste0(nm, ": Item, Response, 3"))
    expect_identical(
      col_widths(out, "bat_1")[seq_len(n_cols)],
      c(44L, 20L, rep(12L, n_cols - 2L)),
      label = paste0(nm, ": battery")
    )
  }
})

test_that("export_crosstab() keeps the same widths when the labels grow (XB-02)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  short <- c("Yes", "No")
  long <- c(
    "Yes, without any doubt at all, in every case that I can think of",
    "No, not under any circumstances that I am able to imagine today"
  )

  for (nm in names(designs)) {
    widths <- list()
    for (labels in list(short, long)) {
      d <- add_gen_fixture(designs[[nm]])
      d@data$q1 <- rep(labels, length.out = nrow(d@data))
      write_gen_vars(d, out, "q1")
      expect_true(
        all(labels %in% sheet_col_a(out, "q1")),
        label = paste0(nm, ": the labels are written")
      )
      widths[[length(widths) + 1L]] <- col_widths(out, "q1")
    }

    expect_gt(min(nchar(long)), 5L * max(nchar(short)))
    expect_identical(widths[[2L]], widths[[1L]], label = nm)
    expect_identical(widths[[1L]], c(44L, 12L, 12L, 12L), label = nm)
  }
})

test_that("export_crosstab() wraps the label column and the heading row (XB-03)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    write_gen_vars(add_gen_fixture(designs[[nm]]), out, "q1")
    col_a <- sheet_col_a(out, "q1")
    h <- match("Response", col_a)
    n_cols <- block_width(out, "q1")
    wb <- openxlsx2::wb_load(out)

    # Column A from the heading row down: the heading and every response
    # label. The two sample-size labels are left out: from the house style
    # they do not wrap (spec 3.21.3), and XY-06 holds that.
    label_rows <- seq.int(h, length(col_a))
    label_rows <- label_rows[!col_a[label_rows] %in% ss_labels]
    expect_gt(length(label_rows), 1L, label = paste0(nm, ": label rows"))
    for (row in label_rows) {
      expect_true(
        cell_wraps(wb, "q1", paste0("A", row)),
        label = paste0(nm, ": A", row, " wraps")
      )
    }
    for (col in seq_len(n_cols)) {
      dims <- openxlsx2::wb_dims(rows = h, cols = col)
      expect_true(
        cell_wraps(wb, "q1", dims),
        label = paste0(nm, ": heading ", dims, " wraps")
      )
    }

    expect_identical(
      row_height(wb, "q1", h),
      30,
      label = paste0(nm, ": the heading row height")
    )
    expect_identical(
      row_height(wb, "q1", h + 3L),
      NA_real_,
      label = paste0(nm, ": a data row has no height")
    )
  }
})

test_that("export_crosstab() freezes the pane under \"top\" and not under \"bottom\" (XB-04)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    write_gen_vars(d, out, "q1", sample_size_display = "top")
    last_ss <- match(ss_labels[[2L]], sheet_col_a(out, "q1"))
    pane <- freeze_pane(out, "q1")
    expect_match(
      pane,
      paste0('ySplit="', last_ss, '"'),
      fixed = TRUE,
      label = paste0(nm, ": top, the split")
    )
    # From the house style the pane also freezes column A, so the top-left
    # cell is in column B (spec 3.21.3, XY-18).
    expect_match(
      pane,
      paste0('topLeftCell="B', last_ss + 1L, '"'),
      fixed = TRUE,
      label = paste0(nm, ": top, the first data row")
    )

    write_gen_vars(d, out, "q1", sample_size_display = "bottom")
    expect_identical(
      freeze_pane(out, "q1"),
      "",
      label = paste0(nm, ": bottom, no pane")
    )
  }
})

test_that("export_crosstab() takes the stacked sheet's pane from its first block (XB-11)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  notes <- c(q1 = "Base: all adults", q2 = "Base: all adults")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_stacked_pane(d, out, c("q1", "q2"), notes)

    col_a <- sheet_col_a(out, "Crosstab")
    expect_identical(
      col_a[1:6],
      c("Question one", "Base: all adults", NA, "Response", ss_labels),
      label = paste0(nm, ": the first block")
    )
    # The second block's first data row, below its own sample-size rows.
    second_ss <- which(col_a == ss_labels[[2L]])
    expect_identical(length(second_ss), 2L, label = paste0(nm, ": 2 blocks"))

    # The sheet holds no battery, so the pane also freezes column A
    # (spec 3.21.3).
    pane <- freeze_pane(out, "Crosstab")
    expect_match(pane, 'topLeftCell="B7"', fixed = TRUE, label = nm)
    expect_match(pane, 'ySplit="6"', fixed = TRUE, label = nm)
    expect_match(pane, 'xSplit="1"', fixed = TRUE, label = nm)
    expect_false(
      grepl(
        paste0('topLeftCell="B', second_ss[[2L]] + 1L, '"'),
        pane,
        fixed = TRUE
      ),
      label = paste0(nm, ": not the second block")
    )
  }
})

test_that("export_crosstab() keeps the stacked pane when the first variable is dropped (XB-12)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    w <- expect_warning(
      write_stacked_pane(
        d,
        out,
        c("all_na_var", "q1"),
        c(q1 = "Base: all adults")
      ),
      class = "surveyreports_warning_all_na_dropped"
    )
    expect_match(conditionMessage(w), "all_na_var", fixed = TRUE, label = nm)

    expect_false(
      "all_na_var" %in% sheet_text(out, "Crosstab"),
      label = paste0(nm, ": nothing written")
    )
    expect_identical(
      sheet_col_a(out, "Crosstab")[1:6],
      c("Question one", "Base: all adults", NA, "Response", ss_labels),
      label = paste0(nm, ": q1 starts at row 1")
    )
    pane <- freeze_pane(out, "Crosstab")
    expect_match(pane, 'topLeftCell="B7"', fixed = TRUE, label = nm)
    expect_match(pane, 'ySplit="6"', fixed = TRUE, label = nm)
    expect_match(pane, 'xSplit="1"', fixed = TRUE, label = nm)
  }
})

test_that("export_crosstab() widens column B of a stacked sheet with a battery (XB-13)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_gen_vars(
      d,
      out,
      c("q1", "bat_1", "bat_2", "bat_3"),
      layout = "stacked",
      variance = NULL
    )
    rows <- sheet_rows(out, "Crosstab")
    col_a <- as.character(rows[[1L]])
    col_b <- as.character(rows[[2L]])

    # The battery block: Item, Response, Total, Male, Female.
    expect_identical(
      col_widths(out, "Crosstab")[1:5],
      c(44L, 20L, 12L, 12L, 12L),
      label = paste0(nm, ": widths")
    )

    # The battery's Response cells sit in column B below its own sample-size
    # rows. From the house style every estimate cell wraps, so the q1 cells
    # in column B wrap too (spec 3.21.3); this row asserts the battery wrap
    # alone.
    ss_at <- which(col_a == ss_labels[[2L]])
    expect_identical(length(ss_at), 2L, label = paste0(nm, ": 2 blocks"))
    bat_rows <- seq.int(ss_at[[2L]] + 1L, length(col_b))
    bat_rows <- bat_rows[!is.na(col_b[bat_rows])]
    expect_identical(
      length(bat_rows),
      sum(vapply(
        c("bat_1", "bat_2", "bat_3"),
        function(v) n_values(d, v),
        integer(1L)
      )),
      label = paste0(nm, ": battery rows")
    )

    wb <- openxlsx2::wb_load(out)
    for (row in bat_rows) {
      expect_true(
        cell_wraps(wb, "Crosstab", paste0("B", row)),
        label = paste0(nm, ": Response B", row, " wraps")
      )
    }
  }
})
