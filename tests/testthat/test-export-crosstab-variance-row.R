# 34. Variance strings, the legend row and the sheet room ----------------------
# Continued from test-export-crosstab-variance.R.

test_that("export_crosstab() writes the variance on its own row under variance_display = \"row\" (XH-17) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (kind in names(pct_blocks)) {
      vars <- pct_blocks[[kind]]
      label <- if (kind == "single") "Response" else "Item"
      lbl <- paste0(nm, ", ", kind)

      write_var_block(d, out, vars, "se", "cell")
      n_cell <- nrow(block_body(out, vars[[1L]], label)$rows)

      write_var_block(d, out, vars, "se", "row")
      body <- block_body(out, vars[[1L]], label)
      expect_identical(
        nrow(body$rows),
        2L * n_cell,
        label = paste0(lbl, ": twice as many rows")
      )

      est_idx <- seq.int(1L, nrow(body$rows), by = 2L)
      var_idx <- est_idx + 1L
      est <- body$rows[est_idx, , drop = FALSE]
      vrows <- body$rows[var_idx, , drop = FALSE]

      # The estimate cells hold no parenthesis and no second line.
      est_cells <- as.character(unlist(est[body$data_cols]))
      expect_false(any(grepl("(", est_cells, fixed = TRUE)), label = lbl)
      expect_false(any(grepl("\n", est_cells, fixed = TRUE)), label = lbl)
      # The label columns of a variance row are blank.
      expect_true(
        all(is.na(unlist(vrows[body$label_cols]))),
        label = paste0(lbl, ": variance-row labels blank")
      )

      # Each variance cell matches the oracle; a cell with no variance
      # string is blank.
      blk <- list(
        est = est,
        col_a = as.character(est[[1L]]),
        heading = body$heading,
        data_cols = body$data_cols
      )
      for (i in seq_along(blk$col_a)[-1L]) {
        if (is.na(blk$col_a[[i]])) {
          blk$col_a[[i]] <- blk$col_a[[i - 1L]]
        }
      }
      n_checked <- 0L
      for (var in vars) {
        ref_total <- var_oracle(d, var, NULL, "se")
        ref_group <- var_oracle(d, var, "group", "se")
        for (r in seq_len(nrow(est))) {
          if (kind != "single" && blk$col_a[[r]] != pct_items[[var]]) {
            next
          }
          value <- var_row_value(kind, var, blk, r)
          for (j in body$data_cols) {
            cell <- var_cell_oracle(
              ref_total,
              ref_group,
              blk$heading[[j]],
              value
            )
            expect_identical(
              as.character(est[[j]][[r]]),
              expected_pct(cell$col_rows, cell$own, 1L),
              label = paste0(lbl, ": estimate ", var, " = ", value)
            )
            v <- expected_variance(cell$col_rows, cell$own, "se")
            expect_identical(
              as.character(vrows[[j]][[r]]),
              if (nzchar(v)) v else NA_character_,
              label = paste0(lbl, ": variance ", var, " = ", value)
            )
            n_checked <- n_checked + 1L
          }
        }
      }
      expect_identical(
        n_checked,
        nrow(est) * length(body$data_cols),
        label = paste0(lbl, ": cells checked")
      )
    }
  }
})

test_that("export_crosstab() writes the legend row only under `variance` (XH-18)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")
  note <- c(q1 = "Base: all adults")
  legends <- c(
    se = "Percentages; standard error in parentheses.",
    ci = "Percentages; 95% confidence interval in parentheses."
  )

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])

    write_var_block(d, out, "q1", NULL, base_notes = note)
    expect_identical(
      sheet_col_a(out, "q1")[1:4],
      c("Question one", "Base: all adults", NA, "Response"),
      label = paste0(nm, ": no legend")
    )
    expect_false(
      any(startsWith(sheet_text(out, "q1"), "Percentages")),
      label = paste0(nm, ": no legend anywhere")
    )

    for (v in names(legends)) {
      write_var_block(d, out, "q1", v, base_notes = note)
      expect_identical(
        sheet_col_a(out, "q1")[1:5],
        c("Question one", "Base: all adults", legends[[v]], NA, "Response"),
        label = paste0(nm, ": ", v)
      )
    }
  }
})

test_that("export_crosstab() names a non-default conf_level in the legend (XH-19) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    write_var_block(d, out, "q1", "ci", conf_level = 0.9)

    col_a <- sheet_col_a(out, "q1")
    expect_identical(
      col_a[[2L]],
      "Percentages; 90% confidence interval in parentheses.",
      label = nm
    )
    expect_false(any(grepl("95%", col_a, fixed = TRUE)), label = nm)

    # The intervals are the 90 percent ones.
    n <- expect_variance_cells(d, out, "q1", "single", "ci", nm, 0.9)
    expect_gt(n, 0L, label = nm)
  }
})

test_that("export_crosstab() writes - alone, with no variance, under both displays (XH-20)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    d@data$q1[d@data$group == "C"] <- NA_character_

    # The oracle: column C has no row with n > 0.
    ref <- var_oracle(d, "q1", "group", "se")
    expect_false(any(ref$n[ref$level == "C"] > 0L), label = nm)

    write_var_block(d, out, "q1", "se", "cell")
    blk <- pct_block(out, "q1", "Response")
    col_c <- as.character(blk$est[[match("C", blk$heading)]])
    col_a <- as.character(blk$est[[match("A", blk$heading)]])
    expect_identical(col_c, rep("-", 3L), label = paste0(nm, ": cell"))
    expect_true(
      all(grepl("\n(", col_a, fixed = TRUE)),
      label = paste0(nm, ": A carries a variance")
    )

    write_var_block(d, out, "q1", "se", "row")
    body <- block_body(out, "q1", "Response")
    j <- match("C", body$heading)
    cells_c <- as.character(body$rows[[j]])
    expect_identical(
      cells_c,
      rep(c("-", NA_character_), 3L),
      label = paste0(nm, ": row")
    )
  }
})

test_that("export_crosstab() writes 0% alone for a cell with no row of its own, under both displays", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    # `Rare` is held only by rows of group A, so B and C answered and nobody
    # there chose it.
    rare_rows <- d@data$group == "A" & seq_len(nrow(d@data)) %% 7L == 0L
    d@data$qz <- ifelse(rare_rows, "Rare", d@data$q1)
    d <- surveycore::set_var_label(d, qz = "Question zero")

    # The oracle: B and C have answers, and no `Rare` row with n > 0.
    ref <- var_oracle(d, "qz", "group", "se")
    for (lvl in c("B", "C")) {
      col_rows <- ref[ref$level == lvl, ]
      expect_true(any(col_rows$n > 0L), label = paste(nm, lvl))
      expect_false(
        any(col_rows$n[col_rows$value == "Rare"] > 0L),
        label = paste(nm, lvl)
      )
    }

    write_var_block(d, out, "qz", "se", "cell")
    blk <- pct_block(out, "qz", "Response")
    r <- which(blk$col_a == "Rare")
    cell <- function(lvl) as.character(blk$est[[match(lvl, blk$heading)]][[r]])
    expect_identical(cell("B"), "0%", label = paste0(nm, ": cell, B"))
    expect_identical(cell("C"), "0%", label = paste0(nm, ": cell, C"))
    expect_match(cell("A"), "\n(", fixed = TRUE, label = paste0(nm, ": A"))

    write_var_block(d, out, "qz", "se", "row")
    body <- block_body(out, "qz", "Response")
    r <- which(as.character(body$rows[[1L]]) == "Rare")
    for (lvl in c("B", "C")) {
      j <- match(lvl, body$heading)
      expect_identical(
        as.character(body$rows[[j]][c(r, r + 1L)]),
        c("0%", NA_character_),
        label = paste0(nm, ": row, ", lvl)
      )
    }
    j <- match("A", body$heading)
    expect_match(
      as.character(body$rows[[j]][[r + 1L]]),
      "^\\(",
      label = paste0(nm, ": row, A")
    )
  }
})
