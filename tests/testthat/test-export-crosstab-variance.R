# 34. Variance strings, the legend row and the sheet room ----------------------
# Under variance = "se" or "ci", each estimate cell shows the standard error
# or the interval in parentheses, one % per number. variance_display = "cell"
# puts it on a second line of the cell; "row" puts it on its own row under the
# estimate row. A legend row under the title says what the parentheses hold.
# The sheet makes room: wider data columns under "ci", and wrapped 30-point
# estimate rows when the value shares the cell. A `-` cell, and a `0%` cell
# with no row of its own, carry no variance (spec 3.12, spec 3.16). The
# expected strings are built here from surveycore::get_freqs(), round() and
# paste0(), never with .fmt_variance() or .fmt_pct().

test_that("export_crosstab() writes the standard error on a second line of the cell (XH-15, XN-09) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (kind in names(pct_blocks)) {
      vars <- pct_blocks[[kind]]
      lbl <- paste0(nm, ", ", kind)
      write_var_block(d, out, vars, "se")
      n <- expect_variance_cells(d, out, vars, kind, "se", lbl)
      expect_gt(n, 0L, label = lbl)
    }
  }
})

test_that("export_crosstab() writes the interval bounds with an en-dash (XH-16, XN-10) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (kind in names(pct_blocks)) {
      vars <- pct_blocks[[kind]]
      lbl <- paste0(nm, ", ", kind)
      write_var_block(d, out, vars, "ci")
      n <- expect_variance_cells(d, out, vars, kind, "ci", lbl)
      expect_gt(n, 0L, label = lbl)

      # One % per bound, and no hyphen-minus between the two bounds.
      blk <- pct_block(
        out,
        vars[[1L]],
        if (kind == "single") "Response" else "Item"
      )
      cells <- as.character(unlist(blk$est[blk$data_cols]))
      second <- sub("^[^\n]*\n", "", cells[grepl("\n", cells, fixed = TRUE)])
      expect_true(
        all(lengths(regmatches(second, gregexpr("%", second))) == 2L),
        label = paste0(lbl, ": two % per interval")
      )
      expect_true(
        all(grepl(paste0("% ", var_en_dash, " "), second, fixed = TRUE)),
        label = paste0(lbl, ": the en-dash separator")
      )
    }
  }
})

test_that("export_crosstab() prints a negative lower bound as surveycore returns it (XH-16a) [numerical]", {
  skip_if_not_installed("surveycore")
  d <- neg_bound_design()
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_crosstab(
    d,
    vars = rq,
    banner = g,
    file_name = out,
    min_eff_n = 0,
    variance = "ci"
  )

  ref <- var_oracle(d, "rq", NULL, "ci")
  own <- ref[ref$value == "Rare", ]
  expect_lt(own$ci_low, 0)
  expect_lt(round(own$ci_low * 100, 1), 0)

  blk <- pct_block(out, "rq", "Response")
  cell <- as.character(blk$est[[match("Full Sample", blk$heading)]][[
    which(blk$col_a == "Rare")
  ]])
  expect_identical(
    cell,
    paste0(
      paste0(round(own$pct * 100, 1), "%"),
      "\n(",
      round(own$ci_low * 100, 1),
      "% ",
      var_en_dash,
      " ",
      round(own$ci_high * 100, 1),
      "%)"
    )
  )
  # The printed lower bound is negative: a hyphen-minus right after the
  # opening parenthesis.
  expect_match(cell, "\n(-", fixed = TRUE)
})
