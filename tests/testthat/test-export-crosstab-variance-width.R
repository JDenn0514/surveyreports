# 34. Variance strings, the legend row and the sheet room ----------------------
# Continued from test-export-crosstab-variance.R.

test_that("export_crosstab() widens every data column under an interval (XB-05)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (display in c("cell", "row")) {
      write_gen_vars(d, out, "q1", variance = "ci", variance_display = display)
      n_cols <- block_width(out, "q1")
      expect_identical(n_cols, 4L, label = paste0(nm, ", ", display))
      expect_identical(
        col_widths(out, "q1")[seq_len(n_cols)],
        c(44L, rep(17L, n_cols - 1L)),
        label = paste0(nm, ", ", display)
      )
    }
  }
})

test_that("export_crosstab() sets the interval width from `decimals` (XB-06)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  widths <- c(`0` = 15L, `2` = 19L)

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (dec in names(widths)) {
      write_gen_vars(
        d,
        out,
        "q1",
        variance = "ci",
        variance_display = "cell",
        decimals = as.integer(dec)
      )
      n_cols <- block_width(out, "q1")
      expect_identical(
        col_widths(out, "q1")[seq_len(n_cols)],
        c(44L, rep(widths[[dec]], n_cols - 1L)),
        label = paste0(nm, ", decimals = ", dec)
      )
    }
  }
})

test_that("export_crosstab() keeps the width of 12 under a standard error (XB-07)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (display in c("cell", "row")) {
      write_gen_vars(d, out, "q1", variance = "se", variance_display = display)
      n_cols <- block_width(out, "q1")
      expect_identical(
        col_widths(out, "q1")[seq_len(n_cols)],
        c(44L, rep(12L, n_cols - 1L)),
        label = paste0(nm, ", ", display)
      )
    }
  }
})

test_that("export_crosstab() wraps every estimate cell when the variance shares it (XB-08)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (kind in names(var_gen_blocks)) {
      blk <- var_gen_blocks[[kind]]
      sheet <- blk$vars[[1L]]
      for (v in c("ci", "se")) {
        lbl <- paste0(nm, ", ", kind, ", ", v)
        write_gen_vars(
          d,
          out,
          blk$vars,
          variance = v,
          variance_display = "cell"
        )
        body <- block_body(out, sheet, blk$label)
        expect_gt(length(body$row_nums), 0L, label = lbl)
        wb <- openxlsx2::wb_load(out)
        for (row in body$row_nums) {
          for (col in body$data_cols) {
            dims <- openxlsx2::wb_dims(rows = row, cols = col)
            expect_true(
              cell_wraps(wb, sheet, dims),
              label = paste0(lbl, ": ", dims, " wraps")
            )
          }
        }
        dims <- openxlsx2::wb_dims(
          rows = body$ss_rows[[1L]],
          cols = body$data_cols[[1L]]
        )
        expect_false(
          cell_wraps(wb, sheet, dims),
          label = paste0(lbl, ": sample-size ", dims, " does not wrap")
        )
      }
    }
  }
})

test_that("export_crosstab() sets each estimate row to 30 points when the variance shares the cell (XB-09)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (kind in names(var_gen_blocks)) {
      blk <- var_gen_blocks[[kind]]
      sheet <- blk$vars[[1L]]
      for (v in c("ci", "se")) {
        lbl <- paste0(nm, ", ", kind, ", ", v)
        write_gen_vars(
          d,
          out,
          blk$vars,
          variance = v,
          variance_display = "cell"
        )
        body <- block_body(out, sheet, blk$label)
        expect_gt(length(body$row_nums), 0L, label = lbl)
        wb <- openxlsx2::wb_load(out)
        for (row in body$row_nums) {
          expect_identical(
            row_height(wb, sheet, row),
            30,
            label = paste0(lbl, ": row ", row)
          )
        }
        for (row in body$ss_rows) {
          expect_identical(
            row_height(wb, sheet, row),
            NA_real_,
            label = paste0(lbl, ": sample-size row ", row)
          )
        }
      }
    }
  }
})

# From the house style every estimate cell wraps under every argument value
# (spec 3.21.3, XY-07), so this row asserts the height half alone.
test_that("export_crosstab() sets no estimate-row height without a second line (XB-10)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  calls <- list(
    list(variance = NULL, variance_display = "cell"),
    list(variance = "ci", variance_display = "row")
  )

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    for (kind in names(var_gen_blocks)) {
      blk <- var_gen_blocks[[kind]]
      sheet <- blk$vars[[1L]]
      for (call in calls) {
        lbl <- paste0(
          nm,
          ", ",
          kind,
          ", ",
          if (is.null(call$variance)) "NULL" else call$variance
        )
        fresh_path(out)
        xt_shared(crosstab_quiet(
          d,
          vars = tidyselect::all_of(blk$vars),
          banner = gen,
          file_name = out,
          min_eff_n = 0,
          variance = call$variance,
          variance_display = call$variance_display
        ))
        body <- block_body(out, sheet, blk$label)
        expect_gt(length(body$row_nums), 0L, label = lbl)
        wb <- openxlsx2::wb_load(out)
        # Every row of the body: the estimate rows, and under "row" the
        # variance rows too.
        for (row in body$row_nums) {
          expect_identical(
            row_height(wb, sheet, row),
            NA_real_,
            label = paste0(lbl, ": row ", row)
          )
        }
      }
    }
  }
})

test_that("export_crosstab() gives column B the interval width when that is larger (XB-14)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  bat <- c("bat_1", "bat_2", "bat_3")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])

    # The stacked sheet: the battery block is Item, Response, Total, Male,
    # Female, so it spans five columns.
    for (dec in c(1L, 3L)) {
      write_gen_vars(
        d,
        out,
        c("q1", bat),
        layout = "stacked",
        variance = "ci",
        variance_display = "cell",
        decimals = dec
      )
      data_w <- 15L + 2L * dec
      expect_identical(
        col_widths(out, "Crosstab")[1:5],
        c(44L, max(20L, data_w), rep(data_w, 3L)),
        label = paste0(nm, ", stacked, decimals = ", dec)
      )
    }

    # The per-question battery sheet: column B is a label column only.
    write_gen_vars(d, out, bat, variance = "ci", decimals = 3L)
    expect_identical(
      col_widths(out, "bat_1")[1:5],
      c(44L, 20L, rep(21L, 3L)),
      label = paste0(nm, ", per question")
    )
  }
})

test_that("export_crosstab() takes variance_display after variance and before conf_level", {
  args <- names(formals(export_crosstab))
  expect_identical(
    args[match("variance", args) + 0:2],
    c("variance", "variance_display", "conf_level")
  )
  expect_identical(
    eval(formals(export_crosstab)$variance_display),
    c("cell", "row")
  )
})
