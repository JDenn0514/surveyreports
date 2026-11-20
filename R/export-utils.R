# Shared utilities for export_topline() and export_crosstab()

# -- Validation ----------------------------------------------------------------

#' @keywords internal
#' @noRd
.validate_export_inputs <- function(
  design,
  vars_resolved,
  file_name,
  conf_level,
  decimals
) {
  # 1. Design type
  if (
    !(S7::S7_inherits(design, surveycore::survey_base) ||
      S7::S7_inherits(design, surveycore::survey_collection))
  ) {
    # nocov start
    # Defensive: callers perform an inline design-type check before calling this
    # helper (per spec), so this branch is unreachable via the public API.
    cli::cli_abort(
      c(
        "x" = "{.arg design} must be a survey design object.",
        "i" = "Got class {.cls {class(design)}}.",
        "v" = "Use {.fn surveycore::as_survey} to create a design object."
      ),
      class = "surveyreports_error_not_survey_object"
    )
    # nocov end
  }

  data_for_check <- if (
    S7::S7_inherits(design, surveycore::survey_collection)
  ) {
    design@surveys[[1L]]@data
  } else {
    design@data
  }

  # 2. vars_resolved non-empty
  if (length(vars_resolved) == 0L) {
    cli::cli_abort(
      c(
        "x" = "{.arg vars} did not select any columns.",
        "i" = "The tidyselect expression resolved to an empty set.",
        "v" = "Use bare column names or a tidyselect helper that matches existing columns."
      ),
      class = "surveyreports_error_vars_empty_selection"
    )
  }

  # 3. All vars exist in data
  missing_vars <- vars_resolved[!vars_resolved %in% names(data_for_check)]
  if (length(missing_vars) > 0L) {
    n_mv <- length(missing_vars)
    cli::cli_abort(
      c(
        "x" = "{n_mv} variable{?s} not found in the design: {.field {missing_vars}}.",
        "i" = "Check for typos or use {.fn names} on the design data.",
        "v" = "Remove or rename the missing variable before calling this function."
      ),
      class = "surveyreports_error_var_not_found"
    )
  }

  # 4. Every member has at least one row in its domain. A filter() domain
  # keeps every row and marks the rows outside it FALSE in the domain column,
  # so a domain that excludes every row leaves nothing to tabulate. It aborts
  # here, before the role guard (spec 3.11). On a collection every member is
  # checked, and the first empty member is named: a wave with nothing to
  # tabulate is a mistake in a trend workbook, as it is in a single design.
  # The zero-row test stays for a design built without surveycore's
  # validator.
  members <- .design_members(design)
  is_collection <- S7::S7_inherits(design, surveycore::survey_collection)
  for (m in seq_along(members)) {
    dat <- members[[m]]@data
    in_domain <- !.has_domain(members[[m]]) ||
      any(dat[[surveycore::SURVEYCORE_DOMAIN_COL]] %in% TRUE)
    if (nrow(dat) > 0L && in_domain) {
      next
    }
    member <- if (is_collection) names(members)[[m]] else NULL
    what <- if (nrow(dat) == 0L) "zero rows" else "no row inside its domain"
    where <- if (is_collection) "Member {.val {member}}" else "The design"
    cli::cli_abort(
      c(
        "x" = "{.arg design} has no rows to tabulate.",
        "i" = paste0(where, " has {what}."),
        "v" = "Use a domain that keeps at least one row."
      ),
      class = "surveyreports_error_empty_domain"
    )
  }

  # 5. file_name ends in .xlsx
  if (!grepl("\\.xlsx$", file_name, ignore.case = TRUE)) {
    cli::cli_abort(
      c(
        "x" = "{.arg file_name} must end in {.val .xlsx}.",
        "i" = "Got {.val {file_name}}.",
        "v" = "Change the file extension to {.val .xlsx}."
      ),
      class = "surveyreports_error_invalid_file_name"
    )
  }

  # 6. conf_level in (0, 1)
  if (
    !is.numeric(conf_level) ||
      length(conf_level) != 1L ||
      is.na(conf_level) ||
      conf_level <= 0 ||
      conf_level >= 1
  ) {
    cli::cli_abort(
      c(
        "x" = "{.arg conf_level} must be a single numeric value in (0, 1).",
        "i" = "Got {.val {conf_level}}.",
        "v" = "Use a value such as {.val 0.95} for a 95% confidence interval."
      ),
      class = "surveyreports_error_invalid_conf_level"
    )
  }

  # 7. decimals is a whole number, 0 or more (spec 3.2)
  if (
    !is.numeric(decimals) ||
      length(decimals) != 1L ||
      !is.finite(decimals) ||
      decimals < 0 ||
      decimals != round(decimals)
  ) {
    cli::cli_abort(
      c(
        "x" = "{.arg decimals} must be a whole number, 0 or more.",
        "i" = "Got {.val {decimals}}.",
        "v" = "Use a whole number such as {.val 0}, {.val 1} or {.val 2}."
      ),
      class = "surveyreports_error_invalid_decimals"
    )
  }

  invisible(TRUE)
}

# -- Effective N ---------------------------------------------------------------

# Raw N and effective N per subgroup, delegated to
# surveycore::get_effective_n(). One source for both counts.
#
# Returns a tibble of `level` (chr), `n` (int) and `n_eff` (dbl):
# - group_var = NULL on a single design: one row, level = NA_character_.
# - group_var = NULL on a survey_collection: one row per member, and level is
#   the wave name from the `.survey` column. The caller joins on the wave name.
# - group_var set: one row per observed level. Levels are labels, in the
#   vocabulary of surveycore::get_freqs(). group_var may name a banner column
#   or the synthetic interaction column.
# na.rm goes to get_effective_n() unchanged. The caller passes the value it
# passes to get_freqs(), so a missing-value banner level has a row here when
# it has a column there.
# Muffles surveycore_warning_small_cell, as the frequency helpers do, and
# raises no warning of its own.
#' @keywords internal
#' @noRd
.resolve_eff_n <- function(design, group_var = NULL, na.rm = TRUE) {
  out <- withCallingHandlers(
    if (is.null(group_var)) {
      surveycore::get_effective_n(design, na.rm = na.rm)
    } else {
      surveycore::get_effective_n(
        design,
        group = !!rlang::sym(group_var),
        na.rm = na.rm
      )
    },
    surveycore_warning_small_cell = function(w) invokeRestart("muffleWarning")
  )

  level <- if (S7::S7_inherits(design, surveycore::survey_collection)) {
    as.character(out[[".survey"]])
  } else if (is.null(group_var)) {
    rep(NA_character_, nrow(out))
  } else {
    as.character(out[[group_var]])
  }

  tibble::tibble(
    level = level,
    n = as.integer(out$n),
    n_eff = as.double(out$n_eff)
  )
}

# -- Metadata readers ----------------------------------------------------------

# TRUE when the design is restricted to a domain. surveycore exports no domain
# accessor, so this is a direct test of the column name. A domain that selects
# every row still counts as a restriction.
#' @keywords internal
#' @noRd
.has_domain <- function(design) {
  surveycore::SURVEYCORE_DOMAIN_COL %in% names(design@data)
}

# A banner column translated from codes to value labels, so its levels match
# the vocabulary of surveycore::get_freqs().
#
# Returns a vector of length nrow(design@data), with NA kept:
# - a factor comes back unchanged, with its level order intact. A character
#   return would let interaction() sort the levels alphabetically.
# - a column with value labels comes back as a factor. Its levels are the
#   labels in ascending order of their codes, the order get_freqs() gives the
#   banner's own column group, so the crossed group follows the same order
#   (spec 3.8, gap 15). A label on two codes is one level, at the position of
#   its lowest code, because factor() rejects a duplicate level. A label whose
#   code holds no row is an unused level; surveycore drops it. A code with no
#   label becomes NA, as it does in get_freqs().
# - any other column comes back as character.
#' @keywords internal
#' @noRd
.banner_levels_labelled <- function(design, col) {
  x <- design@data[[col]]
  if (is.factor(x)) {
    return(x)
  }

  labels <- surveycore::extract_val_labels(
    design,
    tidyselect::all_of(col)
  )[[col]]
  if (is.null(labels)) {
    return(as.character(x))
  }

  code_order <- unique(names(labels)[order(unname(labels))])
  factor(
    names(labels)[match(as.vector(x), unname(labels))],
    levels = code_order
  )
}

# The display heading for a banner column: its variable label, or the column
# name when no label is set.
#
# Returns list(heading = chr(1), fell_back = lgl(1)). It raises no warning.
# The caller collects fell_back across columns and raises one warning.
#' @keywords internal
#' @noRd
.banner_heading <- function(design, col) {
  label <- unname(
    surveycore::extract_var_label(design, tidyselect::all_of(col))[col]
  )
  has_label <- !is.na(label) && nzchar(label)

  list(
    heading = if (has_label) label else col,
    fell_back = !has_label
  )
}

# The keys whose value is the same, and not missing, in every member.
#
# entries is a list of named character vectors, one per member. A key that
# disagrees anywhere, or is missing or NA in any member, is omitted. Returns a
# named character vector, in the key order of the first member.
# For a battery, the shape is transposed (one vector, several variables).
# Reshape it so every member shares one key before the call.
#' @keywords internal
#' @noRd
.unanimous_across <- function(entries) {
  empty <- structure(character(0), names = character(0))
  if (length(entries) == 0L) {
    return(empty)
  }

  first <- entries[[1L]]
  keys <- names(first)
  if (is.null(keys)) {
    return(empty)
  }

  agrees <- vapply(
    keys,
    function(key) {
      all(vapply(
        entries,
        function(e) {
          key %in%
            names(e) &&
            !is.na(e[[key]]) &&
            identical(e[[key]], first[[key]])
        },
        logical(1)
      ))
    },
    logical(1),
    USE.NAMES = FALSE
  )

  first[agrees]
}

# -- Metadata resolvers ---------------------------------------------------------

# The designs to read: every member of a survey_collection, or the one
# survey_base design in a list of length 1. The surveycore metadata readers
# abort on a collection, so this is the only route to them for one.
#' @keywords internal
#' @noRd
.design_members <- function(design) {
  if (S7::S7_inherits(design, surveycore::survey_collection)) {
    return(design@surveys)
  }
  list(design)
}

# The role of each column in cols, for one survey_base design.
#
# Applies the per-variable coercion rule of spec section 3.10 to the `role` key
# of each extract_var_extra() payload. A length-1 character comes back as that
# string, known role or not. An absent entry, an absent key, a length-0 value,
# a length-2 or longer vector and a non-character value all become
# NA_character_. The coercion runs before vapply(), so vapply() only ever sees
# one string and cannot abort on a foreign payload.
# The result carries attr(, "malformed"): the cols whose payload is a length-2
# or longer vector, or a length-1 non-character value. An absent key and a
# length-0 value are not malformed. It is character(0) when there are none.
#' @keywords internal
#' @noRd
.extract_roles_single <- function(design, cols) {
  extra <- surveycore::extract_var_extra(design)
  payloads <- lapply(cols, function(col) {
    entry <- extra[[col]]
    if (is.list(entry)) entry[["role"]] else NULL
  })
  is_role <- vapply(
    payloads,
    function(p) is.character(p) && length(p) == 1L,
    logical(1)
  )

  roles <- vapply(
    seq_along(cols),
    function(i) if (is_role[[i]]) unname(payloads[[i]]) else NA_character_,
    character(1)
  )
  names(roles) <- cols
  attr(roles, "malformed") <- cols[lengths(payloads) > 0L & !is_role]
  roles
}

# The universe text of every variable that has one, for one survey_base
# design, as a named character vector keyed by variable.
#
# An empty string or an NA counts as no universe and is omitted: neither one
# is text a base-note row can show. extract_universe() returns an unnamed
# character(0) when nothing is set, so the empty result is built here with
# names.
#' @keywords internal
#' @noRd
.extract_universe_single <- function(design) {
  universe <- surveycore::extract_universe(design)
  keep <- !is.na(universe) & nzchar(universe)
  if (!any(keep)) {
    return(structure(character(0), names = character(0)))
  }
  universe[keep]
}

# The role lookup for a set of columns. A lookup only: it does not classify,
# warn or drop.
#
# Returns a named character vector, one entry per element of cols, in the
# order of cols. An entry is NA_character_ when no role is set or the payload
# is not a length-1 character (spec section 3.10). It never aborts.
# On a survey_collection it reads each member and keeps a role only when every
# member carries the same one (spec section 3.6). A role that disagrees, or
# that is missing in any member, becomes NA_character_.
#
# The result carries attr(, "malformed"), the cols whose payload is a length-2
# or longer vector or a non-character value, in the order of cols. It is
# character(0) when there are none. On a collection, a column is malformed
# when it is malformed in ANY member. The value of a malformed column stays
# NA_character_: only the attribute tells .apply_role_guard() which NA columns
# warn, because an absent role and a malformed one give the same NA.
# Each member is read once, for the roles and the malformed flags together.
# .unanimous_across() drops the attribute, so it is rebuilt here.
#' @keywords internal
#' @noRd
.resolve_roles <- function(design, cols) {
  per_member <- lapply(
    .design_members(design),
    function(d) .extract_roles_single(d, cols)
  )
  found <- .unanimous_across(per_member)
  malformed <- unlist(lapply(per_member, attr, "malformed"))

  result <- stats::setNames(unname(found[cols]), cols)
  attr(result, "malformed") <- cols[cols %in% malformed]
  result
}

# The caller's base_notes and the design's universe, kept SEPARATE.
#
# Returns list(caller = <named chr or NULL>, universe = <named chr>), or NULL
# when both sources are empty. universe is keyed by variable and is an empty
# named character vector when nothing is set.
# - caller is base_notes as supplied, with no validation here:
#   .validate_base_notes() checks it before this call. A zero-length
#   base_notes counts as empty and comes back as NULL.
# - The text of both sources is verbatim. No "Base:" prefix is added.
# - On a survey_collection, the universe follows the wave unanimity rule of
#   spec section 3.6: a variable whose universe disagrees across members, or
#   is missing in any member, is omitted. This helper applies that rule and no
#   other. The battery rule runs later, in .base_note_for().
#' @keywords internal
#' @noRd
.resolve_base_notes <- function(design, base_notes) {
  caller <- if (length(base_notes) > 0L) base_notes else NULL
  # On a single design, .unanimous_across() of one member returns that
  # member's entries unchanged.
  universe <- .unanimous_across(
    lapply(.design_members(design), .extract_universe_single)
  )

  if (is.null(caller) && length(universe) == 0L) {
    return(NULL)
  }
  list(caller = caller, universe = universe)
}

# -- Selection guards -----------------------------------------------------------

# The warn-and-drop policy of spec section 3.10, for one argument.
#
# Both export functions call it for `vars`; export_crosstab() calls it again
# for `banner`. arg ("vars" or "banner") names the argument in every message.
# empty_class is the error class raised when nothing survives.
# - A column with a non-substantive role is dropped. One
#   surveyreports_warning_role_dropped lists every dropped column and its role.
# - A column with a length-1 role outside the seven known values, or with a
#   malformed payload, is kept. One surveyreports_warning_unknown_role lists
#   every such column. The drop warning comes first (spec section 3.11).
# - A column with no role (NA and not malformed) is kept with no warning.
# - When every column is dropped, it aborts with empty_class and raises no
#   drop warning: the error lists every dropped column and its role.
# It reads var_extra through .resolve_roles() and never reads @variables.
# A design-named column is .reject_design_vars()'s case, which runs first.
# Returns the surviving names as a character vector, in the order of cols.
#' @keywords internal
#' @noRd
.apply_role_guard <- function(design, cols, arg, empty_class) {
  non_substantive <- c("weight", "identifier", "paradata", "free_text")
  substantive <- c("item", "demographic", "treatment")

  roles <- .resolve_roles(design, cols)
  malformed <- cols %in% attr(roles, "malformed")
  roles <- unname(roles)

  dropped <- !is.na(roles) & roles %in% non_substantive
  unknown <- malformed |
    (!is.na(roles) & !roles %in% c(non_substantive, substantive))
  kept <- cols[!dropped]
  dropped_roles <- paste0(cols[dropped], " (", roles[dropped], ")")

  if (length(kept) == 0L) {
    cli::cli_abort(
      c(
        "x" = "Every column in {.arg {arg}} has a non-substantive role.",
        "i" = "Dropped: {dropped_roles}.",
        "v" = paste0(
          "Select a column with a substantive role, or clear the ",
          "{.field role} of a column to keep it."
        )
      ),
      class = empty_class
    )
  }

  if (any(dropped)) {
    cli::cli_warn(
      c(
        "!" = paste0(
          "Dropped {sum(dropped)} column{?s} from {.arg {arg}} for a ",
          "non-substantive role."
        ),
        "i" = "Dropped: {dropped_roles}."
      ),
      class = "surveyreports_warning_role_dropped"
    )
  }

  if (any(unknown)) {
    unknown_roles <- paste0(
      cols[unknown],
      " (",
      ifelse(malformed[unknown], "not a single string", roles[unknown]),
      ")"
    )
    cli::cli_warn(
      c(
        "!" = paste0(
          "{.arg {arg}} has {sum(unknown)} column{?s} with an unrecognized ",
          "{.field role}: {unknown_roles}."
        ),
        "i" = paste0(
          "Each one is kept as a substantive column. The known roles are ",
          "{.val {c(substantive, non_substantive)}}."
        )
      ),
      class = "surveyreports_warning_unknown_role"
    )
  }

  kept
}

# Every column the design itself names, checked against one selection.
#
# cols is the resolved `vars` or `banner`, in input order; arg ("vars" or
# "banner") names the argument in the message. Returns invisible(TRUE) when no
# column matches. Otherwise it aborts with
# surveyreports_error_design_variable_selected for the first match in the
# order of cols, naming the column, arg and the slot (spec section 3.17).
# It runs before the role guard (spec section 3.11). It reads @variables and
# never reads var_extra.
# On a survey_collection, every member is checked: export_topline() accepts a
# collection, and a column any wave uses as a design variable is not a
# question in that wave. The message then names the member.
#
# The reader, design_columns(), returns the column names one survey_base
# design holds in @variables, as a named character vector: the value is a
# column name, the name is its slot. @variables is not a flat list of column
# names, and its slots differ by subclass (surveycore 1.2.0). The reader takes
# only the slots that can hold a column name, and keeps only character values,
# so no comparison runs against TRUE, 0.9 or "JK1":
# - survey_taylor: ids, weights, strata, fpc.
# - survey_replicate: weights, repweights, fpc. Its fpc is a number, never a
#   column, so the character filter removes it.
# - survey_twophase: ids, weights, strata, fpc nested in phase1; ids, strata,
#   probs, fpc nested in phase2; and subset. A flat read finds none of them.
# - survey_nonprob: weights, repweights, ids, strata, fpc.
# Skipped, because they hold no column name: nest, probs_provided,
# visible_vars, type, scale, rscales, fpctype, fpc_applied, fpc_fraction, mse,
# rho, method. A NULL slot is dropped.
# A Taylor design built from probs stores an internal weight column, not the
# probs column, so the probs column is not reachable from @variables.
#' @keywords internal
#' @noRd
.reject_design_vars <- function(design, cols, arg) {
  design_columns <- function(d) {
    v <- d@variables
    slots <- if (S7::S7_inherits(d, surveycore::survey_twophase)) {
      c(
        stats::setNames(
          v$phase1[c("ids", "weights", "strata", "fpc")],
          paste0("phase1$", c("ids", "weights", "strata", "fpc"))
        ),
        stats::setNames(
          v$phase2[c("ids", "strata", "probs", "fpc")],
          paste0("phase2$", c("ids", "strata", "probs", "fpc"))
        ),
        list(subset = v$subset)
      )
    } else if (S7::S7_inherits(d, surveycore::survey_replicate)) {
      v[c("weights", "repweights", "fpc")]
    } else if (S7::S7_inherits(d, surveycore::survey_nonprob)) {
      v[c("weights", "repweights", "ids", "strata", "fpc")]
    } else {
      # survey_taylor, the fourth subclass of the cross-design table.
      v[c("ids", "weights", "strata", "fpc")]
    }

    slots <- slots[vapply(slots, is.character, logical(1))]
    stats::setNames(
      unlist(slots, use.names = FALSE),
      rep(names(slots), lengths(slots))
    )
  }

  members <- .design_members(design)
  is_collection <- S7::S7_inherits(design, surveycore::survey_collection)
  design_cols <- lapply(members, design_columns)

  for (col in cols) {
    for (m in seq_along(design_cols)) {
      hit <- match(col, design_cols[[m]])
      if (is.na(hit)) {
        next
      }
      slot <- names(design_cols[[m]])[[hit]]
      where <- if (is_collection) {
        member <- names(members)[[m]]
        "Member {.val {member}} names it in its {.field {slot}} slot."
      } else {
        "The design names it in its {.field {slot}} slot."
      }
      cli::cli_abort(
        c(
          "x" = paste0(
            "Column {.field {col}} in {.arg {arg}} is a design variable, ",
            "not a question."
          ),
          "i" = where,
          "v" = "Remove {.field {col}} from {.arg {arg}}."
        ),
        class = "surveyreports_error_design_variable_selected"
      )
    }
  }

  invisible(TRUE)
}

# -- Frequency computation helpers ---------------------------------------------

# Extract question_text and var_label from get_freqs meta.
.extract_var_meta <- function(m, var) {
  vm <- m$x[[var]]
  vlabel <- vm$variable_label
  preface <- vm$question_preface

  question_text <- if (!is.null(vlabel) && nchar(vlabel) > 0L) {
    vlabel
  } else if (!is.null(preface) && nchar(preface) > 0L) {
    preface
  } else {
    var
  }

  var_label <- if (!is.null(vlabel) && nchar(vlabel) > 0L) vlabel else var

  list(question_text = question_text, var_label = var_label)
}

# The "chosen" value of one SATA item: the string that marks a selection in
# the frame's `value` column. The rule is code 1, read before value labels
# are applied:
# 1. The item has value labels and one label's code is 1: that label.
# 2. Otherwise, the item's column is logical: "TRUE" (R stores TRUE as 1).
# 3. Otherwise: "1". An item with no code-1 row gets the true-zero rule of
#    .sata_pct_cell().
# A survey_collection reads its first member, the one export_topline()
# classifies on. Called by .build_freq_frame().
#' @keywords internal
#' @noRd
.extract_sata_chosen <- function(design, var) {
  if (S7::S7_inherits(design, surveycore::survey_collection)) {
    design <- design@surveys[[1L]]
  }

  labels <- design@metadata@value_labels[[var]]
  if (!is.null(labels) && !is.null(names(labels))) {
    hit <- which(as.character(labels) == "1" & nzchar(names(labels)))
    if (length(hit) > 0L) {
      return(names(labels)[[hit[[1L]]]])
    }
  }

  if (is.logical(design@data[[var]])) {
    return("TRUE")
  }

  "1"
}

# `frame` with the logical column `sata_chosen`: TRUE on a row whose variable
# is a SATA item and whose value is that item's chosen value, FALSE on every
# other row. `chosen` is a character vector of chosen values, named by SATA
# variable. Called twice by .build_freq_frame(), once per path.
#' @keywords internal
#' @noRd
.build_sata_chosen <- function(frame, chosen) {
  item_chosen <- unname(chosen[frame$variable])
  frame$sata_chosen <- !is.na(frame$value) &
    !is.na(item_chosen) &
    frame$value == item_chosen
  frame
}

# The one surveycore::get_freqs() call of the three frequency helpers below.
# `group` is NULL or the name of the grouping column.
# - It muffles two surveycore warnings by class: surveycore_warning_small_cell,
#   because the floor of spec 3.5 replaces it, and
#   surveycore_warning_all_na_freqs, because the all-NA drop names the
#   variable instead (spec 3.18). Every other warning reaches the caller.
# - Under na.rm = FALSE, get_freqs() aborts on an all-NA column with
#   surveycore_error_all_na. It catches that class alone, and returns the
#   zero-row frame that the na.rm = TRUE call returns, so the all-NA drop
#   removes the variable (spec 2.3, spec 3.13). Under na.rm = TRUE it catches
#   nothing. The na.rm = TRUE call is sliced to zero rows, so the result has
#   no rows whatever the call returns; it keeps the frame's metadata.
#' @keywords internal
#' @noRd
.get_freqs_quiet <- function(design, var, group = NULL, na.rm = TRUE, ...) {
  run <- function(na_rm) {
    withCallingHandlers(
      if (is.null(group)) {
        surveycore::get_freqs(design, !!rlang::sym(var), na.rm = na_rm, ...)
      } else {
        surveycore::get_freqs(
          design,
          !!rlang::sym(var),
          group = !!rlang::sym(group),
          na.rm = na_rm,
          ...
        )
      },
      surveycore_warning_small_cell = function(w) {
        invokeRestart("muffleWarning")
      },
      surveycore_warning_all_na_freqs = function(w) {
        invokeRestart("muffleWarning")
      }
    )
  }
  if (na.rm) {
    return(run(TRUE))
  }
  tryCatch(
    run(FALSE),
    surveycore_error_all_na = function(e) run(TRUE)[0L, , drop = FALSE]
  )
}

# Under na.rm = FALSE, a missing level reads `na_label`: the missing response
# value in `value`, and, when `subgroup` is TRUE, the missing banner level in
# `subgroup_value`. A "total" frame passes subgroup = FALSE, because its
# subgroup_value is NA by construction. Under na.rm = TRUE the frame is
# returned unchanged: a level of NA is then the one unlabelled observed code
# that spec 3.7 keeps (spec 3.13).
#' @keywords internal
#' @noRd
.label_missing <- function(frame, na.rm, na_label, subgroup = TRUE) {
  if (na.rm) {
    return(frame)
  }
  frame$value[is.na(frame$value)] <- na_label
  if (subgroup) {
    frame$subgroup_value[is.na(frame$subgroup_value)] <- na_label
  }
  frame
}

#' @keywords internal
#' @noRd
.compute_total_freq <- function(design, var, ..., na.rm = TRUE) {
  result <- .get_freqs_quiet(design, var, na.rm = na.rm, ...)
  lm <- .extract_var_meta(surveycore::meta(result), var)

  # First column is the response value column (named after `var`)
  names(result)[1L] <- "value"
  result$value <- as.character(result$value)

  result$variable <- var
  result$question_text <- lm$question_text
  result$var_label <- lm$var_label
  result$subgroup_type <- "total"
  result$subgroup_var <- NA_character_
  result$subgroup_value <- NA_character_
  result$subgroup_label <- "Total"

  result
}

#' @keywords internal
#' @noRd
.compute_subgroup_freq <- function(design, var, banner_var, ..., na.rm = TRUE) {
  result <- .get_freqs_quiet(
    design,
    var,
    group = banner_var,
    na.rm = na.rm,
    ...
  )
  lm <- .extract_var_meta(surveycore::meta(result), var)

  # First col: banner var (-> subgroup_value); second: response (-> value)
  names(result)[1L] <- "subgroup_value"
  names(result)[2L] <- "value"
  result$subgroup_value <- as.character(result$subgroup_value)
  result$value <- as.character(result$value)

  result$variable <- var
  result$question_text <- lm$question_text
  result$var_label <- lm$var_label
  result$subgroup_type <- "banner"
  result$subgroup_var <- banner_var
  result$subgroup_label <- banner_var

  result
}

# The name of one interaction: its banner column names joined by the
# multiplication sign. It is the frame's subgroup_var for the crossed rows,
# and the banner_var of a withheld crossed cell.
#' @keywords internal
#' @noRd
.interaction_label <- function(banner_vars) {
  paste(banner_vars, collapse = " \u00d7 ")
}

# The design with the synthetic interaction column `..interaction..` added.
# Each banner column is translated to its value labels first, so a crossed
# level reads `Male x North` and not `1 x 1`. A factor keeps its level order,
# and a labelled column comes back as a factor in code order, so
# interaction() does not sort its levels alphabetically (spec 3.8). The
# frequency helper and the floor both read this one column, so a crossed
# level has the same string in the frame and in the withheld frame (spec 3.5).
#' @keywords internal
#' @noRd
.build_interaction_design <- function(design, banner_vars) {
  labelled <- lapply(banner_vars, function(col) {
    .banner_levels_labelled(design, col)
  })
  design@data[["..interaction.."]] <- do.call(
    interaction,
    c(labelled, list(sep = " \u00d7 "))
  )
  design
}

#' @keywords internal
#' @noRd
.compute_interaction_freq <- function(
  design,
  var,
  banner_vars,
  ...,
  na.rm = TRUE
) {
  design <- .build_interaction_design(design, banner_vars)

  result <- .get_freqs_quiet(
    design,
    var,
    group = "..interaction..",
    na.rm = na.rm,
    ...
  )
  lm <- .extract_var_meta(surveycore::meta(result), var)

  names(result)[1L] <- "subgroup_value"
  names(result)[2L] <- "value"
  result$subgroup_value <- as.character(result$subgroup_value)
  result$value <- as.character(result$value)

  interact_label <- .interaction_label(banner_vars)
  result$variable <- var
  result$question_text <- lm$question_text
  result$var_label <- lm$var_label
  result$subgroup_type <- "interaction"
  result$subgroup_var <- interact_label
  result$subgroup_label <- interact_label

  result
}

# -- Frequency frame builder ---------------------------------------------------

# emit_label_warning = FALSE leaves the missing-label warning to the caller.
# export_crosstab() passes FALSE, because its one warning also names the
# banner columns with no variable label (spec 3.18).
# `na.rm` and `na_label` reach the standard path only. export_crosstab()
# passes its own two; export_topline() passes neither, so its calls run at
# na.rm = TRUE, and the collection path, which only export_topline() takes,
# keeps that value (spec 3.13).
#' @keywords internal
#' @noRd
.build_freq_frame <- function(
  design,
  vars_resolved,
  classify_out,
  banner_resolved = NULL,
  interactions = NULL,
  variance = NULL,
  conf_level = 0.95,
  show_eff_n = FALSE,
  min_eff_n = 0,
  emit_label_warning = TRUE,
  na.rm = TRUE,
  na_label = "No answer"
) {
  freq_args <- list(variance = variance, conf_level = conf_level)

  # The chosen value of each SATA variable, named by variable. Both paths
  # mark the matching rows in the frame's sata_chosen column.
  sata_vars <- vars_resolved[
    vars_resolved %in% classify_out$variable[classify_out$type %in% "sata"]
  ]
  sata_chosen <- vapply(
    sata_vars,
    function(var) .extract_sata_chosen(design, var),
    character(1L),
    USE.NAMES = FALSE
  )
  names(sata_chosen) <- sata_vars

  # survey_collection path
  if (S7::S7_inherits(design, surveycore::survey_collection)) {
    wave_names <- names(design@surveys)

    # Pooled "Total": n-weighted average of per-wave estimates
    total_rows <- lapply(vars_resolved, function(var) {
      wave_freq_list <- lapply(wave_names, function(wn) {
        wd <- design@surveys[[wn]]
        if (!var %in% names(wd@data)) {
          return(NULL)
        }
        do.call(.compute_total_freq, c(list(design = wd, var = var), freq_args))
      })
      wave_freq_list <- wave_freq_list[
        !vapply(wave_freq_list, is.null, logical(1L))
      ]

      if (length(wave_freq_list) == 0L) {
        # nocov start
        # Defensive: the validator checks vars against design@surveys[[1L]]@data,
        # so at least one wave always has the variable.
        return(tibble::tibble(
          value = NA_character_,
          pct = NA_real_,
          n = NA_integer_,
          variable = var,
          question_text = var,
          var_label = var,
          subgroup_type = "total",
          subgroup_var = NA_character_,
          subgroup_value = NA_character_,
          subgroup_label = "Total"
        ))
        # nocov end
      }

      # The question text and label come from the first wave frame that has
      # rows. A wave where the variable is all-NA returns no rows. When no
      # wave has rows, the variable gets no pooled row, and the all-NA drop
      # removes it (spec 2.3).
      has_rows <- vapply(wave_freq_list, nrow, integer(1L)) > 0L
      if (!any(has_rows)) {
        return(NULL)
      }
      combined <- dplyr::bind_rows(wave_freq_list)
      first <- wave_freq_list[[which(has_rows)[[1L]]]]

      pooled <- combined |>
        dplyr::group_by(value) |>
        dplyr::summarise(
          pct = sum(pct * n, na.rm = TRUE) / sum(n, na.rm = TRUE),
          n = sum(n, na.rm = TRUE),
          .groups = "drop"
        )
      pooled$variable <- var
      pooled$question_text <- first$question_text[[1L]]
      pooled$var_label <- first$var_label[[1L]]
      pooled$subgroup_type <- "total"
      pooled$subgroup_var <- NA_character_
      pooled$subgroup_value <- NA_character_
      pooled$subgroup_label <- "Total"
      pooled
    })

    # Per-wave rows
    wave_rows <- lapply(wave_names, function(wn) {
      wd <- design@surveys[[wn]]
      lapply(vars_resolved, function(var) {
        if (!var %in% names(wd@data)) {
          return(tibble::tibble(
            value = NA_character_,
            pct = NA_real_,
            n = NA_integer_,
            variable = var,
            question_text = var,
            var_label = var,
            subgroup_type = "wave",
            subgroup_var = wn,
            subgroup_value = NA_character_,
            subgroup_label = paste0(wn, " (n/a)")
          ))
        }
        r <- do.call(
          .compute_total_freq,
          c(list(design = wd, var = var), freq_args)
        )
        r$subgroup_type <- "wave"
        r$subgroup_var <- wn
        r$subgroup_label <- wn
        r
      }) |>
        dplyr::bind_rows()
    }) |>
      dplyr::bind_rows()

    all_rows <- dplyr::bind_rows(
      dplyr::bind_rows(total_rows),
      wave_rows
    )

    if (show_eff_n) {
      # One effective N per wave, joined on the wave name and not on a
      # subgroup level (spec 4.1). A pooled "total" row has no wave name, so
      # it keeps NA_real_: a pooled figure over waves with different designs
      # is not defined.
      wave_eff_n <- .resolve_eff_n(design)
      all_rows$eff_n <- wave_eff_n$n_eff[
        match(all_rows$subgroup_var, wave_eff_n$level)
      ]
    }

    all_rows <- dplyr::left_join(
      all_rows,
      classify_out[, c("variable", "type", "group", "question_preface")],
      by = "variable"
    )
    names(all_rows)[names(all_rows) == "type"] <- "var_type"
    names(all_rows)[names(all_rows) == "group"] <- "group_id"
    all_rows <- .build_sata_chosen(all_rows, sata_chosen)

    if (emit_label_warning) {
      .emit_missing_label_warning(all_rows)
    }
    return(list(frame = all_rows, suppressed = .empty_suppressed()))
  }

  # Standard path
  # The same na.rm reaches the three frequency helpers and .resolve_eff_n(),
  # so a missing-value banner level has a counts row whenever it has a
  # column, and faces the floor (spec 3.13). Under na.rm = FALSE a missing
  # level reads `na_label` in the frame and in the counts alike, so the join
  # and the set difference below match on it.
  freq_args <- c(freq_args, list(na.rm = na.rm))

  # Withholding (spec 3.5): one .resolve_eff_n() call per banner column and
  # one per interaction, on the synthetic interaction column, then
  # .build_withheld(), which holds the only floor test. The kept levels are
  # the set difference on `level`, so no second comparison runs here. The
  # levels are labels, the vocabulary of the frame's subgroup_value.
  floor_groups <- c(
    lapply(banner_resolved, function(bv) {
      list(name = bv, design = design, col = bv)
    }),
    lapply(interactions, function(int_vars) {
      list(
        name = .interaction_label(int_vars),
        design = .build_interaction_design(design, int_vars),
        col = "..interaction.."
      )
    })
  )
  # A group whose every level is withheld is recorded in emptied_groups, for
  # surveyreports_warning_banner_all_withheld (spec 3.5). That is a test on
  # the kept set, not a second floor comparison.
  kept_levels <- list()
  group_counts <- list()
  withheld_list <- list()
  emptied_groups <- character(0)
  for (g in floor_groups) {
    counts <- .resolve_eff_n(g$design, group_var = g$col, na.rm = na.rm)
    if (!na.rm) {
      counts$level[is.na(counts$level)] <- na_label
    }
    withheld <- .build_withheld(counts, min_eff_n, g$name)
    kept_levels[[g$name]] <- setdiff(counts$level, withheld$level)
    group_counts[[g$name]] <- counts
    withheld_list[[length(withheld_list) + 1L]] <- withheld
    if (nrow(withheld) > 0L && length(kept_levels[[g$name]]) == 0L) {
      emptied_groups <- c(emptied_groups, g$name)
    }
  }
  # No warning is raised here. export_crosstab() raises the withholding
  # warnings from this frame after the all-NA drop, at step 16 of spec 3.11.
  withheld <- dplyr::bind_rows(withheld_list)

  # Frame building
  all_rows <- lapply(vars_resolved, function(var) {
    rows <- list(
      .label_missing(
        do.call(
          .compute_total_freq,
          c(list(design = design, var = var), freq_args)
        ),
        na.rm,
        na_label,
        subgroup = FALSE
      )
    )

    if (!is.null(banner_resolved)) {
      for (banner_var in banner_resolved) {
        if (var == banner_var) {
          next
        } # self-banner drop

        r <- do.call(
          .compute_subgroup_freq,
          c(
            list(design = design, var = var, banner_var = banner_var),
            freq_args
          )
        )
        r <- .label_missing(r, na.rm, na_label)
        # A withheld level leaves the frame, so the column-group builder
        # reads no heading and no cell for it (spec 3.5).
        r <- r[r$subgroup_value %in% kept_levels[[banner_var]], , drop = FALSE]
        rows[[length(rows) + 1L]] <- r
      }
    }

    if (!is.null(interactions)) {
      for (banner_vars in interactions) {
        r <- do.call(
          .compute_interaction_freq,
          c(
            list(design = design, var = var, banner_vars = banner_vars),
            freq_args
          )
        )
        r <- .label_missing(r, na.rm, na_label)
        # A withheld crossed cell leaves the frame, on the same set
        # difference as a banner level (spec 3.5).
        kept <- kept_levels[[.interaction_label(banner_vars)]]
        rows[[length(rows) + 1L]] <- r[
          r$subgroup_value %in% kept,
          ,
          drop = FALSE
        ]
      }
    }

    dplyr::bind_rows(rows)
  }) |>
    dplyr::bind_rows()

  if (show_eff_n) {
    # The full design's effective N, on the "total" rows only, from
    # surveycore (spec 2.3). export_topline() reads it for its percentage
    # header. No caller reads a subgroup row's effective N, so every other
    # row holds NA_real_.
    full_eff_n <- .resolve_eff_n(design)$n_eff
    all_rows$eff_n <- dplyr::if_else(
      all_rows$subgroup_type == "total",
      full_eff_n,
      NA_real_
    )
  }

  all_rows <- dplyr::left_join(
    all_rows,
    classify_out[, c("variable", "type", "group", "question_preface")],
    by = "variable"
  )
  names(all_rows)[names(all_rows) == "type"] <- "var_type"
  names(all_rows)[names(all_rows) == "group"] <- "group_id"
  all_rows <- .build_sata_chosen(all_rows, sata_chosen)

  if (emit_label_warning) {
    .emit_missing_label_warning(all_rows)
  }
  # `suppressed` feeds the footnote of the export_topline() render helpers.
  # Topline passes no banner, so it is always empty. export_crosstab() reads
  # `withheld` and `emptied_groups` instead (spec 3.11, spec 3.14).
  # `group_counts` holds the .resolve_eff_n() frame of each banner column and
  # each interaction, keyed by its name. export_crosstab() builds the counts
  # frame of the sample-size rows from it, so each count is resolved once
  # (spec 3.4).
  list(
    frame = all_rows,
    suppressed = .empty_suppressed(),
    withheld = withheld,
    emptied_groups = emptied_groups,
    group_counts = group_counts
  )
}

# The all-NA drop: step 15 of spec 3.11 in export_crosstab(), step 9 of the
# topline order. It runs after estimation and before the workbook build.
#
# A variable is dropped when `frame` holds no "total" row for it. So the test
# uses the row scope that get_freqs() used: the rows inside the domain on a
# restricted design, and every wave on a collection, whose pooled "total"
# rows are absent only when every wave frame is empty (spec 2.2). A SATA or
# battery item is dropped alone. Its group keeps its type and its group id,
# and leaves the output only when every item is dropped.
#
# Returns list(vars = chr, classify_out = tibble), each less the dropped
# variables, in input order. Raises one surveyreports_warning_all_na_dropped
# that names every dropped variable. When no variable survives, it aborts with
# surveyreports_error_vars_all_na and raises no warning (spec 3.17,
# spec 3.18). The error is raised in the caller's frame, so its message names
# the export function.
#' @keywords internal
#' @noRd
.apply_all_na_drop <- function(
  frame,
  vars,
  classify_out,
  call = rlang::caller_env()
) {
  has_rows <- vars %in% frame$variable[frame$subgroup_type == "total"]
  dropped <- vars[!has_rows]

  if (!any(has_rows)) {
    cli::cli_abort(
      c(
        "x" = "No variable in {.arg vars} has a non-missing value.",
        "i" = "All-NA variable{?s}: {.field {dropped}}.",
        "v" = "Select at least one variable with data in {.arg vars}."
      ),
      class = "surveyreports_error_vars_all_na",
      call = call
    )
  }

  if (length(dropped) > 0L) {
    cli::cli_warn(
      c(
        "!" = paste0(
          "Dropped {length(dropped)} variable{?s} with no non-missing ",
          "value: {.field {dropped}}."
        ),
        "i" = paste0(
          "The check reads the rows the design tabulates: the rows inside ",
          "the domain on a domain-restricted design, and every wave of a ",
          "collection."
        )
      ),
      class = "surveyreports_warning_all_na_dropped"
    )
  }

  list(
    vars = vars[has_rows],
    classify_out = classify_out[!classify_out$variable %in% dropped, ]
  )
}

# Empty suppressed tibble with correct schema
.empty_suppressed <- function() {
  tibble::tibble(
    subgroup_var = character(0L),
    subgroup_value = character(0L),
    eff_n = numeric(0L),
    raw_n = integer(0L),
    threshold = numeric(0L)
  )
}

# Row-1 header for a sata/battery block: the group's shared question_preface,
# falling back to the first member's question_text when no preface exists.
.group_header_text <- function(frame) {
  preface <- frame$question_preface[[1L]]
  if (!is.na(preface) && nchar(preface) > 0L) {
    preface
  } else {
    frame$question_text[[1L]]
  }
}

# The `vars` columns whose question text fell back to the variable name. It
# reads the frequency frame, so a variable with no frame rows (an all-NA
# variable, dropped at step 15 of spec 3.11) is never named (spec 3.18).
#' @keywords internal
#' @noRd
.missing_label_vars <- function(frame) {
  unique(
    frame$variable[
      !is.na(frame$variable) & frame$question_text == frame$variable
    ]
  )
}

# Emit missing-variable-label warning for vars that fell back to the var name
.emit_missing_label_warning <- function(frame) {
  .warn_missing_label(.missing_label_vars(frame))
}

# One surveyreports_warning_missing_variable_label per call, naming every
# `vars` column and every `banner` column with no variable label (spec 3.18).
# Each "i" bullet is written only when its argument has a column to name. No
# column, no warning.
#' @keywords internal
#' @noRd
.warn_missing_label <- function(vars, banner = character(0)) {
  cols <- c(vars, banner)
  if (length(cols) == 0L) {
    return(invisible(NULL))
  }
  cli::cli_warn(
    c(
      "!" = paste0(
        "Variable{?s} {.field {cols}} {?has/have} no ",
        "{.field variable_label}."
      ),
      "i" = if (length(vars) > 0L) "Variable name used as question text.",
      "i" = if (length(banner) > 0L) "Column name used as banner heading."
    ),
    class = "surveyreports_warning_missing_variable_label"
  )
  invisible(NULL)
}

# -- Workbook builder ----------------------------------------------------------

# The workbook both export functions write into (spec 2.3). It adds the
# "About" cover sheet before any question sheet, so "About" is sheet 1 by
# insertion order (spec 3.14). The last six arguments go to
# .write_cover_sheet() unchanged. The defaults are the export_topline() case
# for has_banner and string_cells; `decimals` and `variance` come from the
# caller in both export functions, because the glossary reads them.
#' @keywords internal
#' @noRd
.build_workbook <- function(
  design,
  withheld = NULL,
  min_eff_n = NULL,
  has_banner = FALSE,
  string_cells = FALSE,
  decimals = 1L,
  variance = NULL
) {
  wb <- openxlsx2::wb_workbook()
  wb <- openxlsx2::wb_add_worksheet(wb, "About")
  .write_cover_sheet(
    wb,
    design,
    withheld,
    min_eff_n,
    has_banner,
    string_cells,
    decimals,
    variance
  )
}

# -- Cover sheet ---------------------------------------------------------------

# Writes the "About" sheet, which .build_workbook() has already added
# (spec 3.14). Row 1 is a `Key` / `Value` header. Three blocks follow, with one
# blank row between two blocks and none after the last:
# - Survey metadata: one row per set dataset key, in surveycore's canonical
#   key order, then the `Restricted to` row when .has_domain() is TRUE.
#   Written when any key is set or the design has the domain column. A
#   survey_collection writes one block per wave instead, in @surveys order:
#   the wave name alone in column A, then that wave's rows. A wave with no
#   keys still gets its heading.
# - Subgroups not shown: the minimum in force, then one row per line of
#   .format_withheld_lines(), or one `None` row for a zero-row frame. Written
#   only when `withheld` is not NULL and `min_eff_n` is above 0. NULL is the
#   caller's instruction to write no block; it never means "nothing withheld".
# - What these numbers mean: the glossary of spec 3.15, always written.
# This helper takes no withheld_note argument and reads none (spec 3.14).
#
# Readings where the spec is open:
# - The key column shows the display label of the v0.7.0 spec, section 6.2
#   (survey_name -> Survey, ...), which the test-spec (XA-03) still names as
#   "display labels". A key with no label shows its own name.
# - A single design's survey block has no heading row: the `Key` / `Value`
#   header heads it. A collection's blocks are headed by the wave names, and
#   the header row comes directly before the first one (test-spec TC-05).
# - On a collection, the domain row is written per wave, in that wave's block,
#   because .has_domain() reads one design's @data and a collection has none.
# - The block headings are the block names of the spec 3.14 table.
# - The withheld rows put `Minimum effective sample size` and `Not shown` in
#   column A and the value or line in column B, as Key / Value pairs.
# - Column A is 44 characters wide and column B is 12, the label and data
#   widths of spec 3.16, which spec 3.14 cites. Text in column B overflows
#   into the empty columns to its right. No cell is merged and none wraps.
# - The `Percentages` entry quotes the floor and ceiling strings of
#   .fmt_pct_limits() at `decimals`, so its examples match the cells (spec
#   3.15). Spec 2.2 gives a seven-argument signature with no `decimals`; this
#   helper adds it. export_crosstab() sets string_cells = TRUE, because its
#   cells are strings; export_topline() keeps the FALSE default.
# Returns wb.
#' @keywords internal
#' @noRd
.write_cover_sheet <- function(
  wb,
  design,
  withheld,
  min_eff_n,
  has_banner,
  string_cells,
  decimals,
  variance
) {
  sheet <- "About"
  key_labels <- c(
    survey_name = "Survey",
    data_name = "Dataset",
    vendor = "Vendor",
    field_start = "Field start",
    field_end = "Field end",
    field_period = "Field period"
  )

  cover_rows <- function(a, b = NA_character_, bold = FALSE) {
    data.frame(
      A = a,
      B = b,
      bold = rep(bold, length(a)),
      stringsAsFactors = FALSE
    )
  }

  # The set keys of one survey_base design, then its domain row.
  survey_rows <- function(d) {
    meta <- surveycore::extract_dataset_metadata(d, format = "data_frame")
    labels <- unname(key_labels[meta$key])
    labels[is.na(labels)] <- meta$key[is.na(labels)]
    rows <- cover_rows(labels, meta$value)
    if (.has_domain(d)) {
      n_in <- .resolve_eff_n(d)$n
      rows <- rbind(
        rows,
        cover_rows(
          "Restricted to",
          paste0(n_in, " of ", nrow(d@data), " rows")
        )
      )
    }
    rows
  }

  blocks <- list()

  if (S7::S7_inherits(design, surveycore::survey_collection)) {
    for (wave in names(design@surveys)) {
      blocks[[length(blocks) + 1L]] <- rbind(
        cover_rows(wave, bold = TRUE),
        survey_rows(design@surveys[[wave]])
      )
    }
  } else {
    survey <- survey_rows(design)
    if (nrow(survey) > 0L) {
      blocks[[length(blocks) + 1L]] <- survey
    }
  }

  if (!is.null(withheld) && !is.null(min_eff_n) && min_eff_n > 0) {
    lines <- .format_withheld_lines(withheld, min_eff_n)
    if (length(lines) == 0L) {
      lines <- "None"
    }
    blocks[[length(blocks) + 1L]] <- rbind(
      cover_rows("Subgroups not shown", bold = TRUE),
      cover_rows(
        "Minimum effective sample size",
        format(min_eff_n, scientific = FALSE, trim = TRUE)
      ),
      cover_rows("Not shown", lines)
    )
  }

  # The glossary, in the order of spec 3.15. Each entry is written only when
  # it is true of this workbook. Five terms and three conditions: the
  # issue-66 decision of spec 3.15 keeps the count at five, so
  # variance = "se" adds no entry. The legend row of spec 3.12 names that
  # statistic instead. The em-dash is built from its code point, because
  # R CMD check warns on non-ASCII characters in R code and `air format`
  # rewrites a backslash-u escape as the literal character.
  glossary <- c(
    "Unweighted sample size" = paste(
      "The number of people who answered. It does not change when weights are",
      "applied. Report text writes this as N for the full sample and n for a",
      "subgroup."
    ),
    "Effective sample size (ESS)" = paste(
      "The sample size left after weighting. Weights make some people count",
      "for more than others, and that costs precision, so this number is",
      "smaller than the unweighted sample size",
      intToUtf8(0x2014L),
      "the more the weights vary, the smaller it gets. It adjusts for the",
      "weights alone. It does not adjust for clustered sampling, so on a",
      "clustered survey the true precision is lower than this number",
      "suggests."
    )
  )
  # The entry states the minimum as a number, in the form of the withheld
  # line and the minimum row (spec 3.15, gap 14). The withheld block lists
  # the minimum only under withheld_note = "once", so a pointer to it would
  # be false under "every" and "none".
  if (!is.null(min_eff_n) && min_eff_n > 0 && has_banner) {
    glossary[["Why a column is missing"]] <- paste(
      "A subgroup whose effective sample size falls below the minimum is not",
      "shown. The minimum for this workbook is an effective sample size of",
      paste0(format(min_eff_n, scientific = FALSE, trim = TRUE), "."),
      "The test is on",
      "the size of the subgroup itself, not on how many of its members",
      "answered any one question, so a question that many people skipped can",
      "still be shown for a subgroup that clears the minimum."
    )
  }
  if (string_cells) {
    limits <- .fmt_pct_limits(decimals)
    glossary[["Percentages"]] <- paste(
      "Each percentage is based on the people who answered that question,",
      "which can be fewer than the sample size shown above the table. A value",
      "that is not zero but rounds to zero at the shown precision reads",
      paste0(limits[["floor"]], "."),
      "A value below 100 that rounds to 100 reads",
      paste0(limits[["ceiling"]], "."),
      "A true zero reads 0%. A dash means nobody in that column answered the",
      "question, or it was never asked there."
    )
  }
  if (identical(variance, "ci")) {
    glossary[["Confidence intervals"]] <- paste(
      "The interval is a normal approximation. For a very rare or a",
      "near-unanimous answer a bound can fall below 0 percent or rise above",
      "100 percent. That is a property of the approximation, not a count of",
      "people."
    )
  }
  blocks[[length(blocks) + 1L]] <- rbind(
    cover_rows("What these numbers mean", bold = TRUE),
    cover_rows(names(glossary), unname(glossary))
  )

  # One blank row between two blocks, none after the last.
  body <- blocks[[1L]]
  for (block in blocks[-1L]) {
    body <- rbind(body, cover_rows(NA_character_), block)
  }
  rows <- rbind(cover_rows("Key", "Value", bold = TRUE), body)

  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = rows[, c("A", "B")],
    start_row = 1L,
    start_col = 1L,
    col_names = FALSE,
    na.strings = NULL
  )
  wb <- openxlsx2::wb_add_font(
    wb,
    sheet = sheet,
    dims = "A1:B1",
    bold = TRUE
  )
  for (row in which(rows$bold)[-1L]) {
    wb <- openxlsx2::wb_add_font(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = row, cols = 1L),
      bold = TRUE
    )
  }
  openxlsx2::wb_set_col_widths(
    wb,
    sheet = sheet,
    cols = 1:2,
    widths = c(44, 12)
  )
}

# -- Suppression footnote writer -----------------------------------------------

#' @keywords internal
#' @noRd
.write_suppression_footnote <- function(wb, sheet, suppressed, start_row) {
  # nocov start
  # Unreachable through the public API. Its only callers are the three
  # export_topline() render helpers, and each guards with
  # nrow(suppressed) > 0L. export_topline() passes no banner, so
  # .build_freq_frame() always returns an empty `suppressed` frame to it.
  # export_crosstab() writes .render_block_footer() instead. Spec 2.1 and
  # spec VI keep this helper in the tree until the topline pass retires it.
  if (nrow(suppressed) == 0L) {
    return(invisible(wb))
  }

  # The threshold is min_eff_n, which may be fractional, so it is formatted
  # as text and not with %d.
  for (i in seq_len(nrow(suppressed))) {
    row <- suppressed[i, ]
    text <- sprintf(
      "* %s: %s suppressed (n=%d, threshold=%s)",
      row$subgroup_var,
      row$subgroup_value,
      row$raw_n,
      format(row$threshold, scientific = FALSE, trim = TRUE)
    )
    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = text,
      start_row = start_row + i - 1L,
      start_col = 1L
    )
  }

  invisible(wb)
  # nocov end
}

# -- Base-note support (export_topline() / export_crosstab()) -------------------

#' @keywords internal
#' @noRd
.validate_base_notes <- function(base_notes) {
  if (is.null(base_notes)) {
    return(invisible(TRUE))
  }
  nms <- names(base_notes)
  valid <- is.character(base_notes) &&
    !is.null(nms) &&
    all(!is.na(nms)) &&
    all(nzchar(nms))
  if (!valid) {
    cli::cli_abort(
      c(
        "x" = "{.arg base_notes} must be a fully named character vector or {.val NULL}.",
        "i" = "Got {.cls {class(base_notes)}} of length {length(base_notes)}.",
        "v" = "Name every element after the variable whose table it annotates."
      ),
      class = "surveyreports_error_base_notes_invalid"
    )
  }
  invisible(TRUE)
}

# Base-note text for a rendered table, or NULL when none applies (spec 3.6).
#
# base_notes is the two-element object from .resolve_base_notes(), or NULL.
# 1. The caller's entry for the frame's first variable wins. That is the sole
#    variable of a single-response table, or the first member of a SATA or
#    battery group. A caller entry is exempt from the unanimity rule.
# 2. Otherwise the universe applies, under the unanimity rule: every variable
#    in the frame must carry the same universe text. A single-response table
#    has one variable, so its own universe prints. The frame holds only the
#    members that reach the block, so a dropped member does not veto the note.
# The text is returned verbatim. No "Base:" prefix is added.
#' @keywords internal
#' @noRd
.base_note_for <- function(frame, base_notes) {
  if (is.null(base_notes)) {
    return(NULL)
  }
  var <- frame$variable[[1L]]
  caller <- base_notes$caller
  if (var %in% names(caller)) {
    return(caller[[var]])
  }

  # The battery shape is transposed: one universe vector, several variables.
  # Reshape it so every member shares the one key .unanimous_across() reads.
  # A member with no universe gives NA, which vetoes the note.
  universe <- base_notes$universe
  per_member <- lapply(
    unique(frame$variable),
    function(member) c(universe = unname(universe[member]))
  )
  found <- .unanimous_across(per_member)
  if (length(found) == 0L) {
    return(NULL)
  }
  found[["universe"]]
}

# Italic base-note row directly under a table title, merged across the
# table's columns.
#' @keywords internal
#' @noRd
.write_base_note <- function(wb, sheet, text, row, n_cols) {
  wb <- openxlsx2::wb_add_data(
    wb,
    sheet = sheet,
    x = text,
    start_row = row,
    start_col = 1L
  )
  if (n_cols > 1L) {
    wb <- openxlsx2::wb_merge_cells(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = row, cols = 1L:n_cols)
    )
  }
  openxlsx2::wb_add_font(
    wb,
    sheet = sheet,
    dims = openxlsx2::wb_dims(rows = row, cols = 1L),
    italic = TRUE
  )
}

# -- Total column + true-zero SATA cells -----------------------------------------

# Synthetic column group for the crosstab Total column: rendered from the
# frequency frame's already-computed subgroup_type == "total" rows instead
# of a real banner/interaction subgroup. `total_label` is the heading and
# `spanner` the spanner text (spec 2.3, spec 3.9). export_crosstab() passes
# its resolved total_label and an empty spanner. export_topline() and
# .sata_n_cell() pass nothing, so they keep `Total` in both places.
#' @keywords internal
#' @noRd
.total_col_group <- function(total_label = "Total", spanner = "Total") {
  list(
    spanner = spanner,
    levels = total_label,
    type = "total_col",
    subgroup_var = NA_character_
  )
}

# Frequency-frame rows for one rendered cell: a column group + level,
# optionally narrowed to one variable (sata/battery tables) and/or one
# response value. The synthetic Total group maps to the frame's
# subgroup_type == "total" rows.
#' @keywords internal
#' @noRd
.cell_rows <- function(frame, cg, level, val = NULL, var = NULL) {
  keep <- if (identical(cg$type, "total_col")) {
    frame$subgroup_type == "total"
  } else {
    frame$subgroup_type == cg$type &
      frame$subgroup_var == cg$subgroup_var &
      frame$subgroup_value == level
  }
  if (!is.null(var)) {
    keep <- keep & frame$variable == var
  }
  if (!is.null(val)) {
    keep <- keep & frame$value == val
  }
  frame[keep, ]
}

# SATA "true zero" percentage cell. The item's chosen row is the row the
# frame marks in sata_chosen (code 1; see .extract_sata_chosen()). An item
# whose chosen row is missing but whose base exists (a row for this var +
# column with a genuinely positive n) prints 0 instead of blank -- blank
# stays reserved for "not asked". get_freqs() emits a placeholder row
# (n = 0, pct = NA) for a subgroup with zero non-NA observations even when
# the item was never asked there at all, so "a row exists" alone is not
# sufficient: the row's own n must be > 0.
#' @keywords internal
#' @noRd
.sata_pct_cell <- function(frame, var, cg, level, decimals) {
  any_rows <- .cell_rows(frame, cg, level, var = var)
  one_rows <- any_rows[which(any_rows$sata_chosen), , drop = FALSE]
  if (nrow(one_rows) > 0L && !is.na(one_rows$pct[[1L]])) {
    return(round(one_rows$pct[[1L]] * 100, decimals))
  }
  has_base <- nrow(any_rows) > 0L && any(any_rows$n > 0L, na.rm = TRUE)
  if (has_base) 0 else NA_real_
}

# SATA N cell: the overall total N for the item (never per-banner),
# matching the single "N" column layout; same true-zero rule as
# .sata_pct_cell().
#' @keywords internal
#' @noRd
.sata_n_cell <- function(frame, var) {
  total_any <- .cell_rows(frame, .total_col_group(), "Total", var = var)
  total_one <- total_any[which(total_any$sata_chosen), , drop = FALSE]
  if (nrow(total_one) > 0L && !is.na(total_one$n[[1L]])) {
    return(total_one$n[[1L]])
  }
  has_base <- nrow(total_any) > 0L && any(total_any$n > 0L, na.rm = TRUE)
  if (has_base) 0L else NA_integer_
}

# -- Cell formatters -----------------------------------------------------------
# .fmt_pct() and .fmt_variance() have one call-site file, R/export-crosstab.R,
# but sit here because the spec places them with the shared helpers (spec 2.1).

# One percentage cell, as a string (spec 3.3). `p` is a proportion, as
# surveycore returns it. This helper multiplies by 100, so no call site does
# the arithmetic. The five forms:
# - `-` when the cell has no rows (`has_rows` is FALSE), or when `p` is NA.
#   The spec allows NA in `p` but names no form for NA with rows present;
#   this reads NA as "no estimate" and writes the no-rows form.
# - `0%` when the estimate is exactly 0.
# - the floor string (`<0.1%` at decimals = 1) for 0 < pp < half a unit.
# - the ceiling string (`>99.9%` at decimals = 1) for a value below 100 that
#   rounds to 100.
# - otherwise round(pp, decimals) with a `%`. round() rounds half to even and
#   drops a decimal part that rounds away, so 41.01 prints `41%`.
# A negative value (a lower interval bound, spec 3.12) takes the last form and
# prints with a hyphen-minus. A negative value that rounds to zero prints `0%`,
# because the spec defines the floor only for 0 < pp and R prints -0 as 0.
#' @keywords internal
#' @noRd
.fmt_pct <- function(p, decimals, has_rows) {
  if (!has_rows || is.na(p)) {
    return("-")
  }
  pp <- p * 100
  if (pp == 0) {
    return("0%")
  }
  half_unit <- 0.5 * 10^-decimals
  if (pp > 0 && pp < half_unit) {
    return(.fmt_pct_limits(decimals)[["floor"]])
  }
  if (pp > 100 - half_unit && pp < 100) {
    return(.fmt_pct_limits(decimals)[["ceiling"]])
  }
  paste0(round(pp, decimals), "%")
}

# The floor and ceiling strings at `decimals` places, as a named character
# vector: c(floor = "<0.1%", ceiling = ">99.9%") at decimals = 1. .fmt_pct()
# writes them in a cell, and .write_cover_sheet() quotes them in the
# `Percentages` glossary entry, so the two always agree.
#' @keywords internal
#' @noRd
.fmt_pct_limits <- function(decimals) {
  unit <- 10^-decimals
  c(
    floor = paste0("<", formatC(unit, format = "f", digits = decimals), "%"),
    ceiling = paste0(
      ">",
      formatC(100 - unit, format = "f", digits = decimals),
      "%"
    )
  )
}

# One variance string, as it appears beside an estimate (spec 3.12). `rows`
# holds the get_freqs() row for this cell, with `se` or `ci_low` and `ci_high`
# as proportions. Every number goes through .fmt_pct(), so this helper does no
# arithmetic and inherits the rounding mode and both threshold strings. The
# interval separator is an en-dash (U+2013) with one space on each side. A
# negative lower bound prints with the hyphen-minus that .fmt_pct() writes.
# Returns "" when `variance` is NULL or the cell has no rows. Also returns ""
# when `rows` is empty or its n is 0: a 0% cell with no row of its own has no
# se or bound to print, so it reads 0% alone (spec 3.12, gap 17). Any value of
# `variance` other than NULL and "se" is "ci" here: get_freqs() rejects any
# other value before the workbook is built.
#' @keywords internal
#' @noRd
.fmt_variance <- function(rows, variance, decimals, has_rows) {
  no_own_row <- nrow(rows) == 0L || !isTRUE(rows$n[[1L]] > 0L)
  if (is.null(variance) || !has_rows || no_own_row) {
    return("")
  }
  if (identical(variance, "se")) {
    se <- .fmt_pct(rows$se[[1L]], decimals, has_rows)
    return(paste0("(", se, ")"))
  }
  low <- .fmt_pct(rows$ci_low[[1L]], decimals, has_rows)
  high <- .fmt_pct(rows$ci_high[[1L]], decimals, has_rows)
  # The en-dash is built from its code point. `air format` rewrites a
  # backslash-u escape as the literal character, and R CMD check warns on
  # non-ASCII characters in R code.
  en_dash <- intToUtf8(0x2013L)
  paste0("(", low, " ", en_dash, " ", high, ")")
}

# -- Withholding ---------------------------------------------------------------
# .build_withheld() has one call-site file, R/export-crosstab.R, but sits here
# because the spec places it with the shared helpers (spec 2.1).

# The withheld-subgroup frame for one banner column or one interaction
# (spec 3.5). `counts` is a .resolve_eff_n() frame of level, n and n_eff.
# Returns a tibble of level (chr), banner_var (chr) and n_eff (dbl), one row
# per subgroup whose n_eff is strictly below `min_eff_n`, in the order of
# `counts`. Returns a zero-row tibble of the same columns when no subgroup is
# below the floor, and never NULL.
# THIS IS THE ONLY FLOOR TEST. No other code compares an effective N against
# `min_eff_n`; the caller takes the kept levels as a set difference on level.
# A level whose n_eff is NA is not withheld: an NA comparison is not TRUE, and
# the spec states the test as a strict less-than and nothing more.
#' @keywords internal
#' @noRd
.build_withheld <- function(counts, min_eff_n, banner_var) {
  idx <- which(counts$n_eff < min_eff_n)
  tibble::tibble(
    level = as.character(counts$level[idx]),
    banner_var = rep(as.character(banner_var), length(idx)),
    n_eff = as.numeric(counts$n_eff[idx])
  )
}

# The withheld lines, as text (spec 3.14). One element per row of the
# .build_withheld() frame, in frame order. Each line names the subgroup, its
# banner variable and its effective N at one decimal, and no raw N. Returns
# character(0) for a zero-row frame and for NULL.
# The spec fixes what a line names but gives no exact sentence. This wording
# uses the word "withheld" (spec VI) and the label "effective sample size" of
# the sample-size row (spec 3.4), and states the floor so a line read alone in
# a block footer or a console warning still explains itself.
# A level of NA is the one unlabelled observed code that spec 3.7 keeps. It
# is named `[no value label]`, without quotes, so the line names a missing
# label and not the code or the string "NA" (test-spec XX-08). The spec gives
# no wording for it.
#' @keywords internal
#' @noRd
.format_withheld_lines <- function(withheld, min_eff_n) {
  if (is.null(withheld) || nrow(withheld) == 0L) {
    return(character(0))
  }
  level_text <- ifelse(
    is.na(withheld$level),
    "[no value label]",
    paste0("\"", withheld$level, "\"")
  )
  paste0(
    level_text,
    " (",
    withheld$banner_var,
    ") withheld: effective sample size ",
    formatC(withheld$n_eff, format = "f", digits = 1L),
    ", below the minimum of ",
    format(min_eff_n, scientific = FALSE, trim = TRUE),
    "."
  )
}

# -- Sample-size rows ----------------------------------------------------------
# .write_sample_size_rows() has one call-site file, R/export-crosstab.R, but
# sits here because the spec places it with the shared helpers (spec 2.1).

# The two sample-size rows of one block (spec 3.4). Writes the row label in
# column A, leaves any other label column blank, and writes one cell per row
# of `counts` from column label_cols + 1, in the order of `counts`. The
# unweighted row carries n; the effective row carries n_eff at one decimal and
# is written only when `show_ess` is TRUE. A zero-row `counts` frame writes the
# labels and no data cell. The label cell and the data cells of each row are
# italic and one point smaller than the workbook's base font, which an
# estimate cell uses (spec 3.4). A blank second label column takes no style.
# Returns list(wb = , next_row = ).
#' @keywords internal
#' @noRd
.write_sample_size_rows <- function(
  wb,
  sheet,
  start_row,
  label_cols,
  counts,
  show_ess
) {
  rows <- list(list(label = "Unweighted sample size", values = counts$n))
  if (show_ess) {
    rows[[2L]] <- list(
      label = "Effective sample size",
      values = round(counts$n_eff, 1L)
    )
  }

  base <- openxlsx2::wb_get_base_font(wb)
  size <- as.numeric(base$size$val) - 1
  styled_cols <- c(1L, label_cols + seq_len(nrow(counts)))

  row <- start_row
  for (r in rows) {
    wb <- openxlsx2::wb_add_data(
      wb,
      sheet = sheet,
      x = r$label,
      start_row = row,
      start_col = 1L,
      col_names = FALSE
    )
    if (length(r$values) > 0L) {
      wb <- openxlsx2::wb_add_data(
        wb,
        sheet = sheet,
        x = as.data.frame(matrix(r$values, nrow = 1L)),
        start_row = row,
        start_col = label_cols + 1L,
        col_names = FALSE
      )
    }
    wb <- openxlsx2::wb_add_font(
      wb,
      sheet = sheet,
      dims = openxlsx2::wb_dims(rows = row, cols = styled_cols),
      name = base$name$val,
      size = size,
      italic = TRUE
    )
    row <- row + 1L
  }

  list(wb = wb, next_row = row)
}
