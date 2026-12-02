# 31. Edge cases: response rows and sample sizes -------------------------------
# A block with fewer response rows keeps its sample-size rows, because they
# count the design's rows, not the tabulated variable (spec 3.4, spec 3.19).
# XX-01 and XX-04 turn on the design and the variable, not on a banner, so
# they run against both export functions.

test_that("both export functions report a sample size of 1 on a one-row design (XX-01)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- one_row_design(designs[[nm]])
    expect_identical(tabulated_rows(d), 1L, label = paste0(nm, ": one row"))

    for (fn in export_fns) {
      lbl <- paste0(nm, ", ", fn)
      result <- suppressWarnings(
        write_one(fn, d, out, "q1"),
        classes = "surveycore_warning_single_level"
      )
      expect_identical(result, out, label = paste0(lbl, ": the path"))
      expect_identical(
        block_summary(fn, out, "q1")$n,
        1L,
        label = paste0(lbl, ": the unweighted sample size")
      )
    }
  }
})

test_that("both export functions write one response row for a single-value variable (XX-04)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    d@data$constant <- "Agree"
    d <- surveycore::set_var_label(d, constant = "A constant")

    for (fn in export_fns) {
      lbl <- paste0(nm, ", ", fn)
      write_one(fn, d, out, "q1")
      other <- block_summary(fn, out, "q1")
      write_one(fn, d, out, "constant")
      single <- block_summary(fn, out, "constant")

      expect_identical(single$responses, "Agree", label = lbl)
      expect_gt(length(other$responses), 1L)
      expect_identical(
        single$sizes,
        other$sizes,
        label = paste0(lbl, ": the sample sizes")
      )
    }
  }
})

test_that("export_crosstab() writes no response row for an unused factor level", {
  skip_if_not_installed("surveycore")
  # Row layout only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    d@data$fq <- factor(
      rep(c("Low", "High"), length.out = nrow(d@data)),
      levels = c("Low", "Medium", "High")
    )
    d <- surveycore::set_var_label(d, fq = "A factor")

    write_one("export_crosstab", d, out, "q1")
    other <- block_summary("export_crosstab", out, "q1")
    write_one("export_crosstab", d, out, "fq")
    fq <- block_summary("export_crosstab", out, "fq")

    expect_identical(fq$responses, c("Low", "High"), label = nm)
    expect_false("Medium" %in% sheet_text(out, "fq"), label = nm)
    expect_identical(fq$sizes, other$sizes, label = paste0(nm, ": sizes"))
  }
})

test_that("export_crosstab() writes the stacked layout on one sheet (XX-11)", {
  skip_if_not_installed("surveycore")
  # Row layout only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    fresh_path(out)
    xt_shared(crosstab_quiet(
      guard_design(designs[[nm]]),
      vars = c(q1, q2),
      banner = group,
      file_name = out,
      min_eff_n = 0,
      layout = "stacked"
    ))

    expect_identical(
      openxlsx2::wb_load(out)$sheet_names,
      c("About", "Crosstab"),
      label = paste0(nm, ": two sheets")
    )

    col_a <- sheet_col_a(out, "Crosstab")
    h <- which(col_a == "Response")
    expect_identical(length(h), 2L, label = paste0(nm, ": two blocks"))
    # Each block's sample-size rows sit under its own heading row.
    for (k in 1:2) {
      expect_identical(
        col_a[h[[k]] + 1:2],
        ss_labels,
        label = paste0(nm, ": block ", k)
      )
    }
    # One blank row between the last row of q1 and the title of q2.
    q2_title <- h[[2L]] - 2L
    expect_identical(col_a[[q2_title]], "Question two", label = nm)
    expect_true(is.na(col_a[[q2_title - 1L]]), label = paste0(nm, ": blank"))
    expect_false(
      is.na(col_a[[q2_title - 2L]]),
      label = paste0(nm, ": one blank row")
    )
  }
})

test_that("export_crosstab() counts more rows than the answers, with no warning (XX-12)", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- guard_design(designs[[nm]])
    d@data$q1[1:60] <- NA_character_
    expect_identical(sum(is.na(d@data$q1)), 60L)

    expect_no_warning(write_one("export_crosstab", d, out, "q1"))

    summary <- block_summary("export_crosstab", out, "q1")
    answered <- sum(oracle_freqs(d, "q1")$n)
    expect_identical(summary$n, tabulated_rows(d), label = nm)
    expect_lt(answered, summary$n, label = paste0(nm, ": the response rows"))
  }
})

# 32. Numerical accuracy: the sample-size counts -------------------------------
# The two sample-size rows match surveycore::get_effective_n(), the oracle,
# for the full sample and for a subgroup, and follow the rows the design
# tabulates (spec 3.4, spec 3.20).

test_that("export_crosstab() writes the full-sample unweighted count (XN-01) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_gen_vars(d, out, "q1")
    expect_identical(
      ss_cells(out)$n,
      as.integer(full_counts_oracle(d)$n),
      label = nm
    )
  }
})

test_that("export_crosstab() writes the full-sample effective N (XN-02) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_gen_vars(d, out, "q1")
    expect_equal(
      ss_cells(out)$n_eff,
      round(full_counts_oracle(d)$n_eff, 1L),
      tolerance = 1e-8,
      label = nm
    )
  }
})

test_that("export_crosstab() writes a subgroup's two counts (XN-03) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_gen_vars(d, out, "q1")
    heading <- heading_cells(out, "q1")

    for (level in c("Male", "Female")) {
      cells <- ss_cells(out, match(level, heading))
      ref <- gen_oracle(d, level)
      lbl <- paste0(nm, ": ", level)
      expect_identical(cells$n, as.integer(ref$n), label = paste(lbl, "n"))
      expect_equal(
        cells$n_eff,
        round(ref$n_eff, 1L),
        tolerance = 1e-8,
        label = paste(lbl, "n_eff")
      )
    }
  }
})

test_that("export_crosstab() counts the rows the design tabulates (XN-04) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    write_gen_vars(d, out, "q1")
    expected <- tabulated_rows(d)
    if (nm == "twophase") {
      # The phase-2 subset, not every row of @data.
      expect_identical(expected, 119L)
      expect_lt(expected, nrow(d@data))
    }
    expect_identical(ss_cells(out)$n, expected, label = nm)
  }
})

test_that("export_crosstab() counts the in-domain rows on a restricted design (XN-05) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- add_gen_fixture(designs[[nm]])
    d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d@data$group == "A"
    # Missing q1 answers inside the domain, so the variable's N differs from
    # the in-domain row count.
    d@data$q1[d@data$group == "A"][1:10] <- NA_character_
    write_gen_vars(d, out, "q1")

    expected <- tabulated_rows(d)
    expect_lt(expected, nrow(d@data))
    answered <- sum(oracle_freqs(d, "q1")$n)
    expect_lt(answered, expected, label = paste0(nm, ": the variable's N"))
    expect_identical(ss_cells(out)$n, expected, label = nm)
  }
})

# 33. Percentage cells ---------------------------------------------------------
# Every estimate cell is a string in one of five forms: a rounded percentage,
# `0%`, the floor string, the ceiling string, or `-`. The whole banner column
# of a variable decides between `0%` and `-`: `0%` when people in the column
# answered and nobody chose the category, `-` when nobody there answered
# (spec 3.3, gap 17). The expected strings are built here from
# surveycore::get_freqs() and round(), not with .fmt_pct().

test_that("export_crosstab() writes every estimate cell as a string carrying % (XC-01)", {
  skip_if_not_installed("surveycore")
  # Format only: the design type cannot change it, so taylor is enough.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (kind in names(pct_blocks)) {
      vars <- pct_blocks[[kind]]
      label <- if (kind == "single") "Response" else "Item"
      lbl <- paste0(nm, ", ", kind)
      write_pct_block(d, out, vars)

      types <- estimate_cell_types(out, vars[[1L]], label)
      expect_gt(types$n_cells, 0L, label = lbl)
      expect_identical(
        length(types$types),
        types$n_cells,
        label = paste0(lbl, ": every estimate cell is written")
      )
      expect_true(
        all(types$types %in% c("inlineStr", "s", "str")),
        label = paste0(lbl, ": no estimate cell is numeric")
      )

      blk <- pct_block(out, vars[[1L]], label)
      cells <- as.character(unlist(blk$est[blk$data_cols]))
      expect_true(
        all(grepl(pct_pattern, cells) | cells %in% pct_special),
        label = paste0(lbl, ": every cell is one of the five forms")
      )
    }
  }
})

test_that("export_crosstab() writes each percentage as get_freqs() rounds it (XC-02) [numerical]", {
  skip_if_not_installed("surveycore")
  designs <- make_all_designs(seed = 42)
  expect_identical(length(designs), 4L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (kind in names(pct_blocks)) {
      vars <- pct_blocks[[kind]]
      write_pct_block(d, out, vars)
      n <- expect_pct_cells(d, out, vars, kind, 1L, paste0(nm, ", ", kind))
      expect_gt(n, 0L)
    }
  }
})

test_that("export_crosstab() rounds each percentage to `decimals` (XC-03) [numerical]", {
  skip_if_not_installed("surveycore")
  # Rounding only: XC-02 checks the numbers on all four designs.
  designs <- make_all_designs(seed = 42)["taylor"]
  expect_identical(length(designs), 1L)
  out <- withr::local_tempfile(fileext = ".xlsx")

  for (nm in names(designs)) {
    d <- pct_sata_design(designs[[nm]])
    for (decimals in c(0L, 2L)) {
      for (kind in names(pct_blocks)) {
        vars <- pct_blocks[[kind]]
        write_pct_block(d, out, vars, decimals)
        lbl <- paste0(nm, ", ", kind, ", decimals = ", decimals)
        n <- expect_pct_cells(d, out, vars, kind, decimals, lbl)
        expect_gt(n, 0L)
      }
    }
  }
})

test_that("export_crosstab() writes <0.1% for a nonzero value that rounds to zero (XC-04)", {
  skip_if_not_installed("surveycore")
  d <- rare_design()
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The oracle: 3 in 10,000 overall, 2 and 1 in 5,000 in A and B.
  ref <- pct_oracle(d, "rq")
  expect_equal(ref$pct[ref$value == "Rare"] * 100, 0.03, tolerance = 1e-10)

  cells <- rare_cells(d, out, 1L)
  expect_identical(
    cells$rare,
    c(Total = "<0.1%", A = "<0.1%", B = "<0.1%")
  )
})

test_that("export_crosstab() floor string follows `decimals` (XC-05)", {
  skip_if_not_installed("surveycore")
  d <- rare_design()
  out <- withr::local_tempfile(fileext = ".xlsx")

  expect_identical(
    rare_cells(d, out, 0L)$rare,
    c(Total = "<1%", A = "<1%", B = "<1%")
  )
  # At 2 places the value no longer rounds to zero.
  expect_identical(
    rare_cells(d, out, 2L)$rare,
    c(Total = "0.03%", A = "0.04%", B = "0.02%")
  )
})

test_that("export_crosstab() writes >99.9% for a value below 100 that rounds to 100 (XC-05a)", {
  skip_if_not_installed("surveycore")
  d <- rare_design()
  out <- withr::local_tempfile(fileext = ".xlsx")

  ref <- pct_oracle(d, "rq")
  expect_equal(ref$pct[ref$value == "Agree"] * 100, 99.97, tolerance = 1e-10)

  cells <- rare_cells(d, out, 1L)
  expect_identical(
    cells$agree,
    c(Total = ">99.9%", A = ">99.9%", B = ">99.9%")
  )
  expect_false("100.0%" %in% cells$sheet)
  expect_false("100%" %in% cells$sheet)
})

test_that("export_crosstab() ceiling string follows `decimals` (XC-05b)", {
  skip_if_not_installed("surveycore")
  d <- rare_design()
  out <- withr::local_tempfile(fileext = ".xlsx")

  cells <- rare_cells(d, out, 0L)
  expect_identical(cells$agree, c(Total = ">99%", A = ">99%", B = ">99%"))
  expect_false("100%" %in% cells$sheet)

  # At 2 places the value no longer rounds to 100.
  cells <- rare_cells(d, out, 2L)
  expect_identical(
    cells$agree,
    c(Total = "99.97%", A = "99.96%", B = "99.98%")
  )
  expect_false("100.00%" %in% cells$sheet)
})

test_that("export_crosstab() writes 0% for a category nobody in an answering column chose (XC-06)", {
  skip_if_not_installed("surveycore")
  d <- guard_design(make_all_designs(seed = 42)$taylor)
  # `Rare` is held only by rows of group A, so B and C answered and nobody
  # there chose it.
  rare_rows <- d@data$group == "A" & seq_len(nrow(d@data)) %% 7L == 0L
  d@data$qz <- ifelse(rare_rows, "Rare", d@data$q1)
  d <- surveycore::set_var_label(d, qz = "Question zero")
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The oracle: B and C have answers, and no `Rare` row with n > 0.
  ref <- pct_oracle(d, "qz", "group")
  for (lvl in c("B", "C")) {
    col_rows <- ref[ref$level == lvl, ]
    expect_true(any(col_rows$n > 0L), label = paste0(lvl, " answered"))
    expect_false(
      any(col_rows$n[col_rows$value == "Rare"] > 0L),
      label = paste0(lvl, " has no Rare answer")
    )
  }

  write_pct_block(d, out, "qz")
  blk <- pct_block(out, "qz", "Response")
  r <- which(blk$col_a == "Rare")
  cells <- vapply(
    c("A", "B", "C"),
    function(lvl) {
      as.character(blk$est[[match(lvl, blk$heading)]][[r]])
    },
    character(1L)
  )
  expect_identical(unname(cells[c("B", "C")]), c("0%", "0%"))
  expect_match(cells[["A"]], pct_pattern)
  expect_false(cells[["A"]] %in% pct_special)
})

test_that("export_crosstab() writes 0% and - in a battery block by the same rule (XC-06a)", {
  skip_if_not_installed("surveycore")
  d <- guard_design(make_all_designs(seed = 42)$taylor)
  # Value 5 of bat_1 is held only by rows of group A.
  move <- d@data$group != "A" & d@data$bat_1 == 5L
  d@data$bat_1[move] <- 4L
  # bat_2 was never asked of group C.
  d@data$bat_2[d@data$group == "C"] <- NA_integer_
  out <- withr::local_tempfile(fileext = ".xlsx")

  write_pct_block(d, out, pct_blocks$battery)
  blk <- pct_block(out, "bat_1", "Item")
  response <- as.character(blk$est[[2L]])
  cell <- function(item, value, lvl) {
    r <- which(blk$col_a == item & response == value)
    as.character(blk$est[[match(lvl, blk$heading)]][[r]])
  }

  expect_identical(cell("Item one", "5", "B"), "0%")
  expect_identical(cell("Item one", "5", "C"), "0%")
  expect_match(cell("Item one", "5", "A"), pct_pattern)

  bat_2_values <- response[blk$col_a == "Item two"]
  expect_gt(length(bat_2_values), 0L)
  for (value in bat_2_values) {
    expect_identical(cell("Item two", value, "C"), "-", label = value)
    expect_match(cell("Item two", value, "A"), pct_pattern, label = value)
  }

  # Every cell of the block still matches the oracle.
  expect_pct_cells(d, out, pct_blocks$battery, "battery", 1L, "taylor")
})

test_that("export_crosstab() writes - for a column with no answers (XC-07)", {
  skip_if_not_installed("surveycore")
  d <- guard_design(make_all_designs(seed = 42)$taylor)
  d@data$q1[d@data$group == "C"] <- NA_character_
  out <- withr::local_tempfile(fileext = ".xlsx")

  # The oracle has rows for C, each with n = 0: row presence alone must not
  # drive the cell.
  ref <- pct_oracle(d, "q1", "group")
  c_rows <- ref[ref$level == "C", ]
  expect_gt(nrow(c_rows), 0L)
  expect_true(all(c_rows$n == 0L))

  write_pct_block(d, out, "q1")
  blk <- pct_block(out, "q1", "Response")
  col_c <- as.character(blk$est[[match("C", blk$heading)]])
  col_a <- as.character(blk$est[[match("A", blk$heading)]])
  expect_identical(length(col_c), 3L)
  expect_identical(col_c, rep("-", 3L))
  expect_true(all(grepl(pct_pattern, col_a)))
  expect_false(any(col_a %in% pct_special))
})

test_that("export_crosstab() writes - for a SATA item never asked and 0% for one nobody chose (XC-07a)", {
  skip_if_not_installed("surveycore")
  d <- pct_sata_design(make_all_designs(seed = 42)$taylor)
  in_c <- d@data$group == "C"
  # sata_a, labelled 1 = Yes, was never asked of group C.
  d@data$sata_a[in_c] <- NA
  # sata_b was asked of group C, and nobody there chose it.
  d@data$sata_b[in_c] <- 0L
  out <- withr::local_tempfile(fileext = ".xlsx")

  write_pct_block(d, out, pct_blocks$sata)
  blk <- pct_block(out, "sata_a", "Item")
  col_c <- match("C", blk$heading)
  cell <- function(item) {
    as.character(blk$est[[col_c]][[which(blk$col_a == item)]])
  }

  expect_identical(cell("Option A"), "-")
  expect_identical(cell("Option B"), "0%")
  expect_match(cell("Option C"), pct_pattern)

  # No cell in the block is blank.
  cells <- as.character(unlist(blk$est[blk$data_cols]))
  expect_identical(length(cells), 3L * length(blk$data_cols))
  expect_false(anyNA(cells))
  expect_true(all(nzchar(cells)))

  # Every cell of the block still matches the oracle.
  expect_pct_cells(d, out, pct_blocks$sata, "sata", 1L, "taylor")
})

test_that("export_crosstab() writes every special form apart in one block (XC-08)", {
  skip_if_not_installed("surveycore")
  # Unit weights, 10,000 rows. Column A: 4,998 Agree and 2 Rare. Column B:
  # 2,000 Agree and 2,000 Other, no Rare. Column C: 1,000 rows, no answer.
  df <- data.frame(
    rq = c(
      rep("Rare", 2L),
      rep("Agree", 4998L),
      rep(c("Agree", "Other"), each = 2000L),
      rep(NA_character_, 1000L)
    ),
    g = rep(c("A", "B", "C"), c(5000L, 4000L, 1000L)),
    wt = 1
  )
  d <- surveycore::as_survey(df, weights = wt)
  d <- surveycore::set_var_label(d, rq = "Mixed question", g = "Group")
  out <- withr::local_tempfile(fileext = ".xlsx")

  export_crosstab(d, vars = rq, banner = g, file_name = out, min_eff_n = 0)

  blk <- pct_block(out, "rq", "Response")
  cell <- function(value, lvl) {
    as.character(blk$est[[match(lvl, blk$heading)]][[
      which(blk$col_a == value)
    ]])
  }

  expect_identical(cell("Rare", "A"), "<0.1%")
  expect_identical(cell("Agree", "A"), ">99.9%")
  expect_identical(cell("Other", "A"), "0%")
  expect_identical(cell("Rare", "B"), "0%")
  expect_identical(cell("Agree", "B"), "50%")
  expect_identical(cell("Other", "B"), "50%")
  for (value in c("Rare", "Agree", "Other")) {
    expect_identical(cell(value, "C"), "-", label = value)
  }

  cells <- as.character(unlist(blk$est[blk$data_cols]))
  expect_true(all(c("<0.1%", ">99.9%", "0%", "-", "50%") %in% cells))
})
