# Readers for the house-style tests of test-export-crosstab.R and
# test-export-topline.R, and expected_height(), the row-height formula of
# spec 3.21.6.
#
# expected_height() is written again from the text of spec 3.21.6. It does
# not read R/. A row whose height depends on its text compares the stored
# height with expected_height(), never with the package's own
# .build_row_height().
#
# Every reader takes a workbook loaded from the saved file with
# openxlsx2::wb_load(). A colour reads back as ARGB, so spec #1F3864 is
# "FF1F3864".

# -- The row-height formula of spec 3.21.6 ------------------------------------

# The number of lines `text` takes in a cell `width` characters wide at
# `size` points. The steps are the five steps of spec 3.21.6.
expected_lines <- function(text, width, size, bold = FALSE) {
  # Step 5: an empty text or NA is one line.
  if (length(text) == 0L || is.na(text) || !nzchar(text)) {
    return(1L)
  }
  # Step 1: characters per line.
  b <- if (bold) 0.9 else 1
  cpl <- max(1, floor((width - 1) * 11 / size * b))

  # Step 2: each part between two line breaks starts a new line. The extra
  # "\n" keeps an empty last part, which strsplit() would drop.
  parts <- strsplit(paste0(text, "\n"), "\n", fixed = TRUE)[[1L]]

  total <- 0L
  for (part in parts) {
    words <- strsplit(part, " ", fixed = TRUE)[[1L]]
    n <- 1L
    cur <- NA_integer_
    for (word in words) {
      len <- nchar(word)
      # Step 3: a word joins the line when the result is cpl or less.
      if (is.na(cur)) {
        cur <- len
      } else if (cur + 1L + len <= cpl) {
        cur <- cur + 1L + len
      } else {
        n <- n + 1L
        cur <- len
      }
      # Step 4: a line longer than cpl breaks.
      while (cur > cpl) {
        n <- n + 1L
        cur <- cur - cpl
      }
    }
    total <- total + n
  }
  total
}

# The height in points of a cell that holds `text`: ceiling(lines * 1.35 *
# size + 4), with at least `min_lines` lines. The product is rounded to 8
# places first, so that a product that is a whole number in decimal (2 lines
# at 10 points: 27 + 4 = 31) is not pushed up by a binary rounding error.
expected_height <- function(text, width, size, bold = FALSE, min_lines = 1L) {
  lines <- max(min_lines, expected_lines(text, width, size, bold))
  ceiling(round(lines * 1.35 * size + 4, 8))
}

# -- Workbook readers -----------------------------------------------------------

# The worksheet object of one sheet.
hs_sheet <- function(wb, sheet) {
  wb$worksheets[[match(sheet, wb$get_sheet_names())]]
}

# The value of one XML attribute, or "" when it is absent.
hs_attr <- function(xml, name) {
  pattern <- paste0(".*\\b", name, "=\"([^\"]*)\".*")
  if (grepl(paste0("\\b", name, "=\""), xml)) sub(pattern, "\\1", xml) else ""
}

# The XML of one child element, or "" when it is absent.
hs_child <- function(xml, name) {
  m <- regmatches(
    xml,
    regexpr(paste0("<", name, "(\\s[^>]*)?(/>|>.*?</", name, ">)"), xml)
  )
  if (length(m) == 0L) "" else m
}

# TRUE when a font flag element (<b/>, <i/>) is present and not set to 0.
hs_flag <- function(font, name) {
  el <- hs_child(font, name)
  nzchar(el) && !hs_attr(el, "val") %in% c("0", "false")
}

# One border side as "style colour", or "none".
hs_border_side <- function(border, side) {
  el <- hs_child(border, side)
  style <- if (nzchar(el)) hs_attr(el, "style") else ""
  if (!nzchar(style)) {
    return("none")
  }
  paste(style, hs_attr(hs_child(el, "color"), "rgb"))
}

# The stored style of one cell, resolved to a named list: font, size, bold,
# italic, colour, fill, the four borders, h, v, wrap, indent and numfmt. A
# cell with no style of its own takes style 0, the workbook default.
hs_style <- function(wb, sheet, dims) {
  styles <- wb$styles_mgr$styles
  s <- unname(openxlsx2::wb_get_cell_style(wb, sheet, dims))
  id <- if (length(s) == 0L || is.na(s) || !nzchar(s)) 0L else as.integer(s)
  xf <- styles$cellXfs[[id + 1L]]
  xf_open <- sub("^(<xf[^>]*>).*$", "\\1", xf)
  # An id the xf leaves out is 0, the default entry.
  ref <- function(name) {
    id <- hs_attr(xf_open, name)
    if (nzchar(id)) as.integer(id) + 1L else 1L
  }
  font <- styles$fonts[[ref("fontId")]]
  fill <- styles$fills[[ref("fillId")]]
  border <- styles$borders[[ref("borderId")]]
  align <- hs_child(xf, "alignment")

  fill_type <- hs_attr(hs_child(fill, "patternFill"), "patternType")
  fill_rgb <- if (identical(fill_type, "solid")) {
    hs_attr(hs_child(fill, "fgColor"), "rgb")
  } else {
    "none"
  }

  numfmt_id <- hs_attr(xf_open, "numFmtId")
  # The built-in formats the package can use, then the custom ones.
  builtin <- c("0" = "General", "1" = "0", "3" = "#,##0", "4" = "#,##0.00")
  if (!nzchar(numfmt_id)) {
    numfmt_id <- "0"
  }
  if (numfmt_id %in% names(builtin)) {
    numfmt <- unname(builtin[[numfmt_id]])
  } else {
    fmts <- styles$numFmts
    hit <- fmts[vapply(
      fmts,
      function(f) identical(hs_attr(f, "numFmtId"), numfmt_id),
      logical(1L)
    )]
    numfmt <- if (length(hit) == 0L) {
      numfmt_id
    } else {
      hs_attr(hit[[1L]], "formatCode")
    }
  }

  wrap <- hs_attr(align, "wrapText")
  indent <- hs_attr(align, "indent")
  list(
    font = hs_attr(hs_child(font, "name"), "val"),
    size = as.numeric(hs_attr(hs_child(font, "sz"), "val")),
    bold = hs_flag(font, "b"),
    italic = hs_flag(font, "i"),
    colour = hs_attr(hs_child(font, "color"), "rgb"),
    fill = fill_rgb,
    top = hs_border_side(border, "top"),
    bottom = hs_border_side(border, "bottom"),
    left = hs_border_side(border, "left"),
    right = hs_border_side(border, "right"),
    h = hs_attr(align, "horizontal"),
    v = hs_attr(align, "vertical"),
    wrap = wrap %in% c("1", "true"),
    indent = if (nzchar(indent)) as.integer(indent) else 0L,
    numfmt = numfmt
  )
}

# The style of the cell at `row`, `col`.
hs_style_at <- function(wb, sheet, row, col) {
  hs_style(wb, sheet, openxlsx2::wb_dims(rows = row, cols = col))
}

# Asserts that the stored style of one cell holds every field of `expected`.
# Each field is its own assertion, labelled with `label` and the field name.
expect_hs_style <- function(wb, sheet, row, col, expected, label) {
  got <- hs_style_at(wb, sheet, row, col)
  where <- paste0(label, " ", openxlsx2::wb_dims(rows = row, cols = col))
  for (field in names(expected)) {
    testthat::expect_identical(
      got[[field]],
      expected[[field]],
      label = paste0(where, " ", field)
    )
  }
}

# The stored height of one row, or NA when the row stores none.
hs_height <- function(wb, sheet, row) {
  attrs <- hs_sheet(wb, sheet)$sheet_data$row_attr
  ht <- attrs$ht[attrs$r == as.character(row)]
  if (length(ht) == 0L || is.na(ht) || !nzchar(ht)) {
    NA_real_
  } else {
    as.numeric(ht)
  }
}

# The freeze pane of one sheet: the <pane> XML as one string, "" when the
# sheet has none.
hs_pane <- function(wb, sheet) {
  pane <- hs_sheet(wb, sheet)$freezePane
  if (length(pane) == 0L) "" else pane
}

# The merged ranges of one sheet, as "A1:C1" strings.
hs_merges <- function(wb, sheet) {
  merges <- hs_sheet(wb, sheet)$mergeCells
  if (length(merges) == 0L) {
    return(character(0))
  }
  vapply(
    merges,
    function(m) hs_attr(m, "ref"),
    character(1L),
    USE.NAMES = FALSE
  )
}

# TRUE when the sheet view hides the gridlines.
hs_grid_hidden <- function(wb, sheet) {
  grepl('showGridLines="0"', hs_sheet(wb, sheet)$sheetViews, fixed = TRUE)
}

# The workbook's first font entry, as XML.
hs_first_font <- function(wb) {
  wb$styles_mgr$styles$fonts[[1L]]
}

# The rich-text runs of one cell, from the stored cell XML: a list of
# list(text, font, size, colour). A plain-text cell gives one run with no
# font of its own.
hs_runs <- function(wb, sheet, row, col) {
  cc <- hs_sheet(wb, sheet)$sheet_data$cc
  ref <- paste0(openxlsx2::int2col(col), row)
  is <- cc$is[cc$r == ref]
  if (length(is) == 0L || is.na(is)) {
    return(list())
  }
  # (?s) lets `.` match the line break inside the second run.
  runs <- regmatches(is, gregexpr("(?s)<r>.*?</r>", is, perl = TRUE))[[1L]]
  lapply(runs, function(run) {
    rpr <- hs_child(run, "rPr")
    text <- sub("(?s).*<t[^>]*>(.*)</t>.*", "\\1", run, perl = TRUE)
    list(
      text = text,
      font = hs_attr(hs_child(rpr, "rFont"), "val"),
      size = as.numeric(hs_attr(hs_child(rpr, "sz"), "val")),
      colour = hs_attr(hs_child(rpr, "color"), "rgb")
    )
  })
}

# TRUE when the cell at `row`, `col` is stored as a number: it has a value
# and its type is numeric, not a string or rich text.
hs_is_number <- function(wb, sheet, row, col) {
  cc <- hs_sheet(wb, sheet)$sheet_data$cc
  hit <- cc[cc$r == paste0(openxlsx2::int2col(col), row), , drop = FALSE]
  nrow(hit) == 1L &&
    hit$c_t %in% c("", "n") &&
    nzchar(hit$v) &&
    !is.na(suppressWarnings(as.numeric(hit$v)))
}

# The stored width of each column of one sheet, as the integer part, indexed
# by column number. openxlsx2 1.28 stores a set width w as w + 0.711.
hs_widths <- function(wb, sheet) {
  out <- integer(0)
  for (a in hs_sheet(wb, sheet)$cols_attr) {
    if (!grepl('width="', a, fixed = TRUE)) {
      next
    }
    from <- as.integer(hs_attr(a, "min"))
    to <- as.integer(hs_attr(a, "max"))
    out[from:to] <- as.integer(floor(as.numeric(hs_attr(a, "width"))))
  }
  out
}

# -- The house-style literals of spec 3.21 ------------------------------------

hs_navy <- "FF1F3864"
hs_box <- "thin FF7F7F7F"
hs_rule_heading <- "medium FF1F3864"
hs_rule_counts <- "thin FF1F3864"
hs_edge <- "medium FF1F3864"
hs_stripe <- "FFEDF1F8"
