# 36. House style ---------------------------------------------------------------
# Every crosstab question sheet and the About sheet take house style B1
# (spec 3.21). These rows read the saved file and compare each stored style
# against the literals of spec 3.21.3 and 3.21.5. The readers and
# expected_height() are in helper-house-style.R.

test_that("export_crosstab() sets the base font and hides the gridlines (XY-01)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (layout in c("per_question", "stacked")) {
      lbl <- paste0(nm, ", ", layout)
      wb <- hy_write(d, out, hy_mixed, layout = layout)

      font <- hs_first_font(wb)
      expect_match(font, '<name val="Calibri"/>', fixed = TRUE, label = lbl)
      expect_match(font, '<sz val="11"/>', fixed = TRUE, label = lbl)
      expect_match(font, '<color rgb="FF000000"/>', fixed = TRUE, label = lbl)
      expect_false(
        grepl("<scheme", font, fixed = TRUE),
        label = paste0(lbl, ": no scheme")
      )

      sheets <- wb$get_sheet_names()
      expect_identical(
        length(sheets),
        if (layout == "per_question") 4L else 2L,
        label = paste0(lbl, ": the sheets")
      )
      for (sheet in sheets) {
        expect_true(
          hs_grid_hidden(wb, sheet),
          label = paste0(lbl, ": ", sheet, " hides the gridlines")
        )
      }
    }
  }
})

test_that("export_crosstab() writes the title row as a navy band (XY-02)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- hy_write(add_gen_fixture(designs[[nm]]), out, "q1")
    n <- block_width(out, "q1")
    expect_identical(n, 4L, label = paste0(nm, ": block width"))

    expect_hs_style(wb, "q1", 1L, 1L, hy_title, nm)
    expect_true(
      paste0("A1:", openxlsx2::int2col(n), "1") %in% hs_merges(wb, "q1"),
      label = paste0(nm, ": the title is merged across the block")
    )
    for (col in seq_len(n)) {
      expect_identical(
        hs_style_at(wb, "q1", 1L, col)$fill,
        hs_navy,
        label = paste0(nm, ": title column ", col, " fill")
      )
    }
  }
})

test_that("export_crosstab() styles the base-note and legend rows (XY-03)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- hy_write(
      add_gen_fixture(designs[[nm]]),
      out,
      "q1",
      base_notes = c(q1 = "Base: all adults"),
      variance = "se"
    )
    col_a <- sheet_col_a(out, "q1")
    expect_identical(col_a[[2L]], "Base: all adults", label = nm)
    expect_match(col_a[[3L]], "standard error", fixed = TRUE, label = nm)
    n <- block_width(out, "q1")

    for (row in 2:3) {
      expect_true(
        paste0("A", row, ":", openxlsx2::int2col(n), row) %in%
          hs_merges(wb, "q1"),
        label = paste0(nm, ": row ", row, " is merged")
      )
      for (col in seq_len(n)) {
        expect_hs_style(wb, "q1", row, col, hy_note, nm)
      }
    }
  }
})

test_that("export_crosstab() styles the spanner row (XY-04)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    wb <- hy_write(d, out, "q1", banner = c("gen", "reg"))
    expect_identical(
      heading_cells(out, "q1"),
      c("Response", "Full Sample", "Male", "Female", "North", "South"),
      label = paste0(nm, ": the heading row")
    )
    spanners <- spanner_cells(out, "q1")
    expect_identical(spanners[c(3L, 5L)], c("Gender", "Region"), label = nm)

    # The spanner row is row 2: no base note and no legend.
    merges <- hs_merges(wb, "q1")
    expect_true(all(c("C2:D2", "E2:F2") %in% merges), label = nm)
    for (col in 3:6) {
      expect_hs_style(wb, "q1", 2L, col, hy_spanner, nm)
    }
    for (col in 1:2) {
      expect_identical(
        hs_style_at(wb, "q1", 2L, col)$fill,
        "none",
        label = paste0(nm, ": empty spanner column ", col)
      )
    }
  }
})

test_that("export_crosstab() styles the heading row (XY-05)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    wb <- hy_write(d, out, "q1", banner = c("gen", "reg"))
    h <- match("Response", sheet_col_a(out, "q1"))
    expect_identical(h, 3L, label = nm)

    for (col in 1:6) {
      expected <- c(hy_heading, h = if (col == 1L) "left" else "center")
      expect_hs_style(wb, "q1", h, col, expected, nm)
    }
  }
})

test_that("export_crosstab() styles the sample-size rows (XY-06)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  calls <- list(
    top = list(),
    no_ess = list(show_ess = FALSE),
    bottom = list(sample_size_display = "bottom")
  )
  formats <- c("#,##0", "#,##0.0")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (kind in names(calls)) {
      lbl <- paste0(nm, ", ", kind)
      wb <- do.call(hy_write, c(list(d, out, "q1"), calls[[kind]]))
      n <- block_width(out, "q1")
      ss_rows <- hy_rows_of(out, "q1", ss_labels)
      expect_identical(
        length(ss_rows),
        if (kind == "no_ess") 1L else 2L,
        label = paste0(lbl, ": the sample-size rows")
      )

      for (k in seq_along(ss_rows)) {
        row <- ss_rows[[k]]
        expect_hs_style(wb, "q1", row, 1L, c(hy_ss, h = "left"), lbl)
        for (col in seq.int(2L, n)) {
          expected <- c(hy_ss, h = "right", numfmt = formats[[k]])
          expect_hs_style(wb, "q1", row, col, expected, lbl)
          expect_true(
            hs_is_number(wb, "q1", row, col),
            label = paste0(lbl, ": row ", row, ", column ", col, " number")
          )
        }
      }

      last_ss <- max(ss_rows)
      if (kind == "bottom") {
        body <- seq.int(match("Response", sheet_col_a(out, "q1")) + 1L, last_ss)
        for (row in body) {
          for (col in seq_len(n)) {
            expect_false(
              identical(hs_style_at(wb, "q1", row, col)$bottom, hs_rule_counts),
              label = paste0(lbl, ": no navy rule at row ", row)
            )
          }
        }
        for (col in seq_len(n)) {
          expect_identical(
            hs_style_at(wb, "q1", last_ss, col)$bottom,
            hs_box,
            label = paste0(lbl, ": the box bottom, column ", col)
          )
        }
      } else {
        for (col in seq_len(n)) {
          expect_identical(
            hs_style_at(wb, "q1", last_ss, col)$bottom,
            hs_rule_counts,
            label = paste0(lbl, ": the rule under the counts, column ", col)
          )
        }
      }
    }
  }
})

test_that("export_crosstab() styles the label and estimate cells (XY-07)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  calls <- list(
    none = list(variance = NULL),
    se_row = list(variance = "se", variance_display = "row")
  )

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (kind in names(calls)) {
      lbl <- paste0(nm, ", ", kind)
      wb <- do.call(hy_write, c(list(d, out, "q1"), calls[[kind]]))
      n <- block_width(out, "q1")
      est_rows <- hy_rows_of(out, "q1", hy_q1_values(d))
      expect_identical(length(est_rows), 3L, label = lbl)

      for (row in est_rows) {
        expect_hs_style(wb, "q1", row, 1L, hy_label, lbl)
        for (col in seq.int(2L, n)) {
          expect_hs_style(wb, "q1", row, col, hy_estimate, lbl)
        }
      }
    }
  }
})

test_that("export_crosstab() stripes alternate rows of a single and a SATA block (XY-08)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write(d, out, hy_mixed)
    blocks <- list(
      q1 = list(label = "Response", rows = hy_q1_values(d)),
      sata_a = list(
        label = "Item",
        rows = c("Option A", "Option B", "Option C")
      )
    )

    for (sheet in names(blocks)) {
      blk <- blocks[[sheet]]
      lbl <- paste0(nm, ", ", sheet)
      n <- block_width(out, sheet, blk$label)
      body <- hy_rows_of(out, sheet, blk$rows)
      expect_identical(length(body), 3L, label = lbl)

      for (j in seq_along(body)) {
        for (col in seq_len(n)) {
          expect_identical(
            hs_style_at(wb, sheet, body[[j]], col)$fill,
            if (j %% 2L == 0L) hs_stripe else "none",
            label = paste0(lbl, ": body row ", j, ", column ", col)
          )
        }
      }
      # The title, spanner, heading and sample-size rows take no stripe.
      for (row in seq_len(min(body) - 1L)) {
        for (col in seq_len(n)) {
          expect_false(
            identical(hs_style_at(wb, sheet, row, col)$fill, hs_stripe),
            label = paste0(lbl, ": row ", row, ", column ", col, " no stripe")
          )
        }
      }
    }
  }
})

test_that("export_crosstab() styles the battery block by item (XY-09)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  items <- c("Item one", "Item two", "Item three")
  item_label <- list(
    font = "Calibri",
    size = 11,
    bold = TRUE,
    italic = FALSE,
    colour = "FF000000",
    h = "left",
    v = "top",
    wrap = TRUE
  )

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write(d, out, hy_mixed)
    col_a <- sheet_col_a(out, "bat_1")
    col_b <- as.character(sheet_rows(out, "bat_1")[[2L]])
    h <- match("Item", col_a)
    n <- block_width(out, "bat_1", "Item")
    expect_identical(n, 5L, label = nm)

    starts <- hy_rows_of(out, "bat_1", items)
    expect_identical(length(starts), 3L, label = paste0(nm, ": 3 items"))
    ends <- c(starts[-1L] - 1L, length(col_b))

    for (k in seq_along(starts)) {
      rows <- seq.int(starts[[k]], ends[[k]])
      lbl <- paste0(nm, ", item ", k)
      expect_hs_style(wb, "bat_1", starts[[k]], 1L, item_label, lbl)
      expect_true(
        all(is.na(col_a[rows[-1L]])),
        label = paste0(lbl, ": column A blank below the label")
      )
      for (row in rows) {
        expect_hs_style(wb, "bat_1", row, 2L, hy_label, lbl)
        for (col in seq_len(n)) {
          expect_identical(
            hs_style_at(wb, "bat_1", row, col)$fill,
            if (k == 2L) hs_stripe else "none",
            label = paste0(lbl, ": row ", row, ", column ", col, " fill")
          )
        }
      }
    }

    # No merged range starts in column A below the heading row.
    for (ref in hs_merges(wb, "bat_1")) {
      first <- strsplit(ref, ":", fixed = TRUE)[[1L]][[1L]]
      row <- as.integer(gsub("[A-Z]", "", first))
      expect_false(
        grepl("^A[0-9]+$", first) && row > h,
        label = paste0(nm, ": ", ref, " is not in column A")
      )
    }
  }
})

test_that("export_crosstab() writes the interval as a second run in the cell (XY-10)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write(d, out, "q1", variance = "ci", variance_display = "cell")
    n <- block_width(out, "q1")
    est_rows <- hy_rows_of(out, "q1", hy_q1_values(d))
    expect_identical(length(est_rows), 3L, label = nm)

    for (row in est_rows) {
      for (col in seq.int(2L, n)) {
        lbl <- paste0(nm, ": ", openxlsx2::wb_dims(rows = row, cols = col))
        runs <- hs_runs(wb, "q1", row, col)
        expect_identical(length(runs), 2L, label = paste0(lbl, " runs"))
        expect_false(grepl("\n", runs[[1L]]$text, fixed = TRUE), label = lbl)
        expect_identical(runs[[1L]]$font, "Calibri", label = lbl)
        expect_identical(runs[[1L]]$size, 11, label = lbl)
        expect_identical(runs[[1L]]$colour, "FF000000", label = lbl)
        expect_match(runs[[2L]]$text, "^\n\\(", label = lbl)
        expect_identical(runs[[2L]]$font, "Calibri", label = lbl)
        expect_identical(runs[[2L]]$size, 9, label = lbl)
        expect_identical(runs[[2L]]$colour, "FF595959", label = lbl)
      }
    }
  }
})

test_that("export_crosstab() styles the variance row (XY-11)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write(d, out, "q1", variance = "se", variance_display = "row")
    n <- block_width(out, "q1")
    est_rows <- hy_rows_of(out, "q1", hy_q1_values(d))
    expect_identical(length(est_rows), 3L, label = nm)

    for (row in est_rows) {
      for (col in seq.int(2L, n)) {
        expect_hs_style(wb, "q1", row + 1L, col, hy_variance, nm)
      }
      for (col in seq_len(n)) {
        expect_identical(
          hs_style_at(wb, "q1", row + 1L, col)$fill,
          hs_style_at(wb, "q1", row, col)$fill,
          label = paste0(nm, ": variance row ", row + 1L, ", column ", col)
        )
      }
    }
    # The second estimate row is striped, so its variance row is too.
    expect_identical(
      hs_style_at(wb, "q1", est_rows[[2L]] + 1L, 1L)$fill,
      hs_stripe,
      label = paste0(nm, ": the striped variance row")
    )
  }
})

test_that("export_crosstab() draws the block box and leaves the withheld line bare (XY-12)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (display in c("top", "bottom")) {
      lbl <- paste0(nm, ", ", display)
      wb <- hy_write_withheld(d, out, sample_size_display = display)
      col_a <- sheet_col_a(out, "q1")
      n <- block_width(out, "q1")
      expect_identical(n, 3L, label = paste0(lbl, ": Female withheld"))

      last_table <- if (display == "top") {
        max(hy_rows_of(out, "q1", hy_q1_values(d)))
      } else {
        match(ss_labels[[2L]], col_a)
      }
      withheld_row <- last_table + 1L
      expect_match(col_a[[withheld_row]], "withheld", fixed = TRUE, label = lbl)
      expect_identical(length(col_a), withheld_row, label = lbl)

      for (col in seq_len(n)) {
        expect_identical(
          hs_style_at(wb, "q1", 1L, col)$top,
          hs_box,
          label = paste0(lbl, ": title top, column ", col)
        )
        expect_identical(
          hs_style_at(wb, "q1", last_table, col)$bottom,
          hs_box,
          label = paste0(lbl, ": last table row bottom, column ", col)
        )
      }
      for (row in seq_len(last_table)) {
        expect_identical(
          hs_style_at(wb, "q1", row, 1L)$left,
          hs_box,
          label = paste0(lbl, ": A", row, " left")
        )
        expect_identical(
          hs_style_at(wb, "q1", row, n)$right,
          hs_box,
          label = paste0(lbl, ": last column, row ", row, " right")
        )
      }
      for (col in seq_len(n)) {
        s <- hs_style_at(wb, "q1", withheld_row, col)
        for (side in c("top", "bottom", "left", "right")) {
          expect_identical(
            s[[side]],
            "none",
            label = paste0(lbl, ": withheld line, column ", col, ", ", side)
          )
        }
      }
    }
  }
})

test_that("export_crosstab() draws a navy rule at the left edge of each column group (XY-13)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_reg_fixture(add_gen_fixture(designs[[nm]]))
    wb <- hy_write(
      d,
      out,
      "q1",
      banner = c("gen", "reg"),
      interactions = list(c("gen", "reg"))
    )
    n <- block_width(out, "q1")
    spanners <- spanner_cells(out, "q1")
    expect_identical(
      spanners[c(3L, 5L, 7L)],
      c("Gender", "Region", "Gender × Region"),
      label = nm
    )
    # The groups: Total in B, then Gender, Region and the crossed group.
    firsts <- c(2L, 3L, 5L, 7L)
    expect_gt(n, 7L, label = paste0(nm, ": the crossed group is written"))
    spanner_row <- 2L
    body <- hy_rows_of(out, "q1", hy_q1_values(d))
    last_table <- max(body)

    for (row in seq_len(last_table)) {
      for (col in seq_len(n)) {
        left <- hs_style_at(wb, "q1", row, col)$left
        lbl <- paste0(nm, ": ", openxlsx2::wb_dims(rows = row, cols = col))
        if (col %in% firsts && row >= spanner_row) {
          expect_identical(left, hs_edge, label = paste0(lbl, " edge"))
        } else {
          expect_false(identical(left, hs_edge), label = paste0(lbl, " none"))
        }
      }
    }
    for (row in body) {
      for (col in seq_len(n)) {
        expect_identical(
          hs_style_at(wb, "q1", row, col)$bottom,
          if (row == last_table) hs_box else "none",
          label = paste0(nm, ": response row ", row, ", column ", col)
        )
      }
    }
  }
})

test_that("export_crosstab() writes each withheld line merged under the block (XY-14)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write_withheld(d, out)
    n <- block_width(out, "q1")
    last_table <- max(hy_rows_of(out, "q1", hy_q1_values(d)))
    row <- last_table + 1L
    expect_match(
      sheet_col_a(out, "q1")[[row]],
      "withheld",
      fixed = TRUE,
      label = nm
    )
    expect_true(
      paste0("A", row, ":", openxlsx2::int2col(n), row) %in%
        hs_merges(wb, "q1"),
      label = paste0(nm, ": the withheld line is merged")
    )
    for (col in seq_len(n)) {
      expect_hs_style(wb, "q1", row, col, hy_note, nm)
    }
  }
})

test_that("export_crosstab() sizes the merged rows from their text, and no other row (XY-15)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  expect_gt(nchar(hy_long_label), 140L)
  expect_gt(nchar(hy_gen_label), 55L)

  for (nm in names(designs)) {
    d <- surveycore::set_var_label(
      add_gen_fixture(designs[[nm]]),
      q1 = hy_long_label,
      gen = hy_gen_label
    )
    wb <- hy_write(d, out, "q1", base_notes = c(q1 = "Base: all adults"))
    col_a <- sheet_col_a(out, "q1")
    expect_identical(col_a[1:2], c(hy_long_label, "Base: all adults"))
    h <- match("Response", col_a)
    expect_identical(h, 4L, label = nm)
    widths <- hs_widths(wb, "q1")
    n <- block_width(out, "q1")
    block <- sum(widths[seq_len(n)])

    title <- expected_height(hy_long_label, block, 12, bold = TRUE)
    expect_gt(title, 21)
    expect_identical(
      hs_height(wb, "q1", 1L),
      title,
      label = paste0(nm, ": title")
    )
    expect_identical(hs_height(wb, "q1", 2L), 18, label = paste0(nm, ": note"))
    spanner <- max(
      34,
      expected_height(hy_gen_label, sum(widths[3:4]), 11, TRUE)
    )
    expect_identical(
      hs_height(wb, "q1", 3L),
      spanner,
      label = paste0(nm, ": spanner")
    )
    expect_identical(
      hs_height(wb, "q1", h),
      30,
      label = paste0(nm, ": heading")
    )
    for (row in seq.int(h + 1L, length(col_a))) {
      expect_identical(
        hs_height(wb, "q1", row),
        NA_real_,
        label = paste0(nm, ": row ", row, " stores no height")
      )
    }
  }
})

test_that("export_crosstab() sets 30 points on an interval row and nothing else (XY-16)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    wb <- hy_write(d, out, "q1", variance = "ci", variance_display = "cell")
    est_rows <- hy_rows_of(out, "q1", hy_q1_values(d))
    n_rows <- length(sheet_col_a(out, "q1"))
    for (row in est_rows) {
      expect_identical(
        hs_height(wb, "q1", row),
        30,
        label = paste0(nm, ", cell: row ", row)
      )
    }
    for (row in seq_len(n_rows)) {
      expect_false(
        hs_height(wb, "q1", row) %in% c(31, 17),
        label = paste0(nm, ", cell: row ", row, " is not 31 or 17")
      )
    }

    wb <- hy_write(d, out, "q1", variance = "se", variance_display = "row")
    est_rows <- hy_rows_of(out, "q1", hy_q1_values(d))
    n_rows <- length(sheet_col_a(out, "q1"))
    for (row in c(est_rows, est_rows + 1L)) {
      expect_identical(
        hs_height(wb, "q1", row),
        NA_real_,
        label = paste0(nm, ", row: row ", row)
      )
    }
    for (row in seq_len(n_rows)) {
      expect_false(
        hs_height(wb, "q1", row) %in% c(31, 17),
        label = paste0(nm, ", row: row ", row, " is not 31 or 17")
      )
    }
  }
})

test_that("export_crosstab() sizes the battery title and leaves its item rows unsized (XY-17)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  item_label <- paste(
    rep("How much do you trust this source", 3L),
    collapse = " "
  )
  expect_gt(nchar(item_label), 90L)

  for (nm in names(designs)) {
    d <- surveycore::set_var_label(
      add_gen_fixture(designs[[nm]]),
      bat_1 = item_label
    )
    wb <- hy_write(d, out, c("bat_1", "bat_2", "bat_3"))
    col_a <- sheet_col_a(out, "bat_1")
    expect_identical(col_a[[1L]], "Please rate the following items:")
    h <- match("Item", col_a)
    n <- block_width(out, "bat_1", "Item")
    block <- sum(hs_widths(wb, "bat_1")[seq_len(n)])
    expect_identical(block, 100L, label = paste0(nm, ": 44 + 20 + 3 x 12"))

    expect_identical(
      hs_height(wb, "bat_1", 1L),
      max(21, expected_height(col_a[[1L]], block, 12, bold = TRUE)),
      label = paste0(nm, ": title")
    )
    expect_identical(
      hs_height(wb, "bat_1", h),
      30,
      label = paste0(nm, ": heading")
    )
    first <- match(item_label, col_a)
    expect_false(is.na(first), label = paste0(nm, ": the item label"))
    for (row in seq.int(first, length(col_a))) {
      expect_identical(
        hs_height(wb, "bat_1", row),
        NA_real_,
        label = paste0(nm, ": response row ", row)
      )
    }
  }
})

test_that("export_crosstab() freezes column A on a single and a SATA sheet (XY-18)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- hy_write(add_gen_fixture(designs[[nm]]), out, hy_mixed)
    for (sheet in c("q1", "sata_a")) {
      pane <- hs_pane(wb, sheet)
      lbl <- paste0(nm, ", ", sheet)
      expect_match(pane, 'xSplit="1"', fixed = TRUE, label = lbl)
      expect_match(pane, 'ySplit="5"', fixed = TRUE, label = lbl)
      expect_match(pane, 'topLeftCell="B6"', fixed = TRUE, label = lbl)
    }
  }
})

test_that("export_crosstab() freezes columns A and B on a battery sheet (XY-19)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- hy_write(add_gen_fixture(designs[[nm]]), out, hy_mixed)
    pane <- hs_pane(wb, "bat_1")
    expect_match(pane, 'xSplit="2"', fixed = TRUE, label = nm)
    expect_match(pane, 'ySplit="5"', fixed = TRUE, label = nm)
    expect_match(pane, 'topLeftCell="C6"', fixed = TRUE, label = nm)
  }
})

test_that("export_crosstab() freezes A, or A and B with a battery, on the stacked sheet (XY-20)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  with_battery <- c("q1", "bat_1", "bat_2", "bat_3")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    wb <- hy_write(d, out, c("q1", "q2"), layout = "stacked")
    pane <- hs_pane(wb, "Crosstab")
    expect_match(pane, 'xSplit="1"', fixed = TRUE, label = nm)
    expect_match(pane, 'topLeftCell="B6"', fixed = TRUE, label = nm)

    wb <- hy_write(d, out, with_battery, layout = "stacked")
    pane <- hs_pane(wb, "Crosstab")
    expect_match(pane, 'xSplit="2"', fixed = TRUE, label = nm)
    expect_match(pane, 'topLeftCell="C6"', fixed = TRUE, label = nm)

    wb <- hy_write(
      d,
      out,
      with_battery,
      layout = "stacked",
      sample_size_display = "bottom"
    )
    expect_identical(
      hs_pane(wb, "Crosstab"),
      "",
      label = paste0(nm, ": bottom")
    )
  }
})

test_that("export_crosstab() styles each stacked block on its own columns (XY-21)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write(
      d,
      out,
      c("q1", "bat_1", "bat_2", "bat_3"),
      layout = "stacked"
    )
    col_a <- sheet_col_a(out, "Crosstab")
    bat_top <- match("Please rate the following items:", col_a)
    blank <- bat_top - 1L
    q1_last <- blank - 1L
    last <- nrow(sheet_rows(out, "Crosstab"))
    expect_true(is.na(col_a[[blank]]), label = paste0(nm, ": the blank row"))

    blocks <- list(
      q1 = list(rows = seq_len(q1_last), n = 4L, firsts = c(2L, 3L)),
      battery = list(rows = seq.int(bat_top, last), n = 5L, firsts = c(3L, 4L))
    )
    for (b in names(blocks)) {
      blk <- blocks[[b]]
      lbl <- paste0(nm, ", ", b)
      top <- blk$rows[[1L]]
      expect_identical(
        hs_style_at(wb, "Crosstab", top, 1L)$fill,
        hs_navy,
        label = paste0(lbl, ": title band")
      )
      for (row in blk$rows) {
        expect_identical(
          hs_style_at(wb, "Crosstab", row, blk$n)$right,
          hs_box,
          label = paste0(lbl, ": right box, row ", row)
        )
        expect_false(
          identical(hs_style_at(wb, "Crosstab", row, blk$n - 1L)$right, hs_box),
          label = paste0(lbl, ": no right box inside, row ", row)
        )
        if (row > top) {
          for (col in blk$firsts) {
            expect_identical(
              hs_style_at(wb, "Crosstab", row, col)$left,
              hs_edge,
              label = paste0(lbl, ": edge, row ", row, ", column ", col)
            )
          }
        }
      }
    }
    # Column E is outside the q1 block, so its cells there take no style.
    for (row in blocks$q1$rows) {
      s <- hs_style_at(wb, "Crosstab", row, 5L)
      expect_identical(s$fill, "none", label = paste0(nm, ": E", row))
      expect_identical(s$right, "none", label = paste0(nm, ": E", row))
    }
    # The blank row between the blocks.
    for (col in 1:5) {
      s <- hs_style_at(wb, "Crosstab", blank, col)
      lbl <- paste0(nm, ": blank row, column ", col)
      expect_identical(s$fill, "none", label = lbl)
      for (side in c("top", "bottom", "left", "right")) {
        expect_identical(s[[side]], "none", label = paste(lbl, side))
      }
    }
    expect_identical(
      hs_height(wb, "Crosstab", blank),
      NA_real_,
      label = paste0(nm, ": the blank row stores no height")
    )
  }
})

test_that("export_crosstab() styles each About block as a small table (XY-22)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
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
  body <- list(
    font = "Calibri",
    size = 11,
    colour = "FF000000",
    h = "left",
    v = "top",
    wrap = TRUE
  )

  for (nm in names(designs)) {
    wb <- hy_write_about(designs[[nm]], out)
    about <- about_sheet(out)
    heads <- c(
      1L,
      match("Subgroups not shown", about$A),
      match("What these numbers mean", about$A)
    )
    expect_false(anyNA(heads), label = paste0(nm, ": three blocks"))
    lasts <- c(heads[-1L] - 2L, nrow(about))

    for (k in seq_along(heads)) {
      lbl <- paste0(nm, ", block ", k)
      for (col in 1:2) {
        expect_hs_style(wb, "About", heads[[k]], col, heading, lbl)
        expect_identical(
          hs_style_at(wb, "About", heads[[k]], col)$top,
          hs_box,
          label = paste0(lbl, ": box top")
        )
        expect_identical(
          hs_style_at(wb, "About", lasts[[k]], col)$bottom,
          hs_box,
          label = paste0(lbl, ": box bottom")
        )
      }
      for (row in seq.int(heads[[k]], lasts[[k]])) {
        expect_identical(
          hs_style_at(wb, "About", row, 1L)$left,
          hs_box,
          label = paste0(lbl, ": A", row, " left")
        )
        expect_identical(
          hs_style_at(wb, "About", row, 2L)$right,
          hs_box,
          label = paste0(lbl, ": B", row, " right")
        )
      }
      rows <- seq.int(heads[[k]] + 1L, lasts[[k]])
      for (j in seq_along(rows)) {
        for (col in 1:2) {
          expected <- c(
            body,
            bold = col == 1L && k == 3L,
            fill = if (j %% 2L == 0L) hs_stripe else "none"
          )
          expect_hs_style(wb, "About", rows[[j]], col, expected, lbl)
        }
      }
    }

    expect_identical(hs_widths(wb, "About")[1:2], c(44L, 90L), label = nm)
    expect_identical(hs_merges(wb, "About"), character(0), label = nm)
    expect_identical(hs_pane(wb, "About"), "", label = nm)
    for (row in seq_len(nrow(about))) {
      for (col in 1:2) {
        expect_false(
          identical(hs_style_at(wb, "About", row, col)$left, hs_edge),
          label = paste0(nm, ": About row ", row, ", column ", col)
        )
      }
    }
  }
})

test_that("export_crosstab() stores no height on any About row (XY-23)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    wb <- hy_write_about(designs[[nm]], out)
    n_rows <- nrow(about_sheet(out))
    expect_gt(n_rows, 10L)
    for (row in seq_len(n_rows)) {
      expect_identical(
        hs_height(wb, "About", row),
        NA_real_,
        label = paste0(nm, ": About row ", row)
      )
    }
    expect_identical(hs_merges(wb, "About"), character(0), label = nm)
  }
})

test_that("export_crosstab() sizes the legend and withheld rows from their text (XY-24)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  note <- paste(
    rep("Base: adults who took part in the survey and answered it", 4L),
    collapse = "; "
  )
  expect_gt(nchar(note), 190L)

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    wb <- hy_write_withheld(
      d,
      out,
      variance = "se",
      base_notes = c(q1 = note)
    )
    col_a <- sheet_col_a(out, "q1")
    expect_identical(col_a[[2L]], note, label = nm)
    n <- block_width(out, "q1")
    block <- sum(hs_widths(wb, "q1")[seq_len(n)])

    base <- expected_height(note, block, 10)
    expect_gt(base, 18)
    expect_identical(
      hs_height(wb, "q1", 2L),
      base,
      label = paste0(nm, ": note")
    )
    expect_identical(
      hs_height(wb, "q1", 3L),
      18,
      label = paste0(nm, ": legend")
    )

    body <- hy_rows_of(out, "q1", hy_q1_values(d))
    lines <- seq.int(max(body) + 1L, length(col_a))
    expect_gt(length(lines), 0L)
    for (row in lines) {
      expect_match(col_a[[row]], "withheld", fixed = TRUE, label = nm)
      expect_identical(
        hs_height(wb, "q1", row),
        max(18, expected_height(col_a[[row]], block, 10)),
        label = paste0(nm, ": withheld row ", row)
      )
    }
    # Open: the test-spec row also says the response rows store no height.
    # Its call sets variance = "se" at the default variance_display = "cell",
    # where spec 3.16 and 3.21.6 fix an estimate row at 30 points, as XB-09
    # and XY-16 assert. That clause waits for a decision and is not asserted.
  }
})
