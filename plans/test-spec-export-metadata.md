# Test-spec — export-metadata

**Status:** SPEC_READY
**Version:** 0.24.0
**Date:** 2026-11-19
**Id:** `export-metadata`
**Branch:** `feature/export-metadata`
**Standards read:** `.claude/rules/testing.md`,
`.claude/standards/function-documentation.md`

---

## Document purpose

This document is the validation contract for the metadata behavior of both
export functions and for the rebuilt output of `export_crosstab()`. It lists the
scenarios, the oracle, the fixtures, the tolerances and the gates. It describes
observable behavior only: the arguments a call receives, and the workbook or the
condition that follows.

`.claude/rules/testing.md` is authoritative for file structure, block naming,
assertion style, coverage, cross-design coverage and data generation. This
document does not restate those rules. It adds what is specific to this change.

It supersedes v0.3.0, which validated the metadata work alone against the old
crosstab output.

---

## Functions under test

| Function | Signature under test |
|---|---|
| `export_crosstab()` | `design, vars, banner, file_name, layout, interactions, min_eff_n, variance, variance_display, conf_level, sample_size_display, show_ess, decimals, show_total, total_label, na.rm, na_label, withheld_note, base_notes` |
| `export_topline()` | `design, vars, file_name, conf_level, decimals, variance, show_n, show_eff_n, base_notes` — **unchanged** |

`export_topline()` has no `banner` argument and no withholding. No banner
scenario and no withholding scenario is written against it.

`export_crosstab()` rejects a `survey_collection`. No collection scenario is
written against it.

`pub_type`, `show_n` and `show_eff_n` no longer exist on `export_crosstab()`. A
call passing any of them must fail, and that is a scenario, not an assumption —
`XE-07`.

---

## Template section coverage

`.claude/rules/testing.md` gives a section template for each test file: ten
sections for `test-export-topline.R` and twelve for `test-export-crosstab.R`.
The titles below are that file's, unchanged. Every section is either covered by
named scenarios or marked N/A with the reason. An N/A is a decision, not a gap.

### `test-export-crosstab.R`

| # | Template section | Status |
|---|---|---|
| 1 | Happy paths — a non-empty file with the expected sheet, all design types | covered — `XC-01`, `XS-01`, `XA-01`, `XA-13`, `XR-01`, `XR-02`, and the **Result structure** list. `XA-05b` for the glossary minimum at every `withheld_note` value, and `XY-24` for the heights of the legend and withheld rows |
| 2 | Multiple variables — every variable name appears in the workbook | covered — `XA-08`, `XW-09`, `XX-11`, and `XV-14` for several variables dropped at once |
| 3 | Layout — per_question and stacked | covered — `XH-07`, `XX-11`, `XB-11` for the freeze pane on the stacked sheet, `XB-12` for the pane when the first variable is dropped, and `XB-13` for the width of column B on a stacked sheet that holds a battery. The house style adds `XY-20` and `XY-21` for the stacked sheet |
| 4 | Banner columns — one column group per banner level, plus Total | covered — `XH-01`, `XH-02`, `XH-06`, `XH-08`, `XH-08a`, `XH-08b`, `XH-09`, `XH-09a` |
| 5 | Interactions — crossed banner variables | covered — `XH-03`, `XH-04`, `XH-05`, `XH-05a` for the code order of a value-labelled banner, `XW-06`, `XW-07`, `XN-08` |
| 6 | Self-banner — a variable used as its own banner | covered — `XX-09` |
| 7 | var_type dispatch — SATA and battery blocks | covered — `XD-01` for the two block shapes, `XB-01` and `XB-13` for the battery's second label column, `XM-12` to `XM-15` for group survival under the role guard, `XX-14` and `XX-15` for group survival under the all-NA drop, and `XX-17` under `na.rm = FALSE`, `XS-10`, `XC-06a` and `XC-07a` for single cells, and `XY-08`, `XY-09`, `XY-17` and `XY-19` for the house style of each shape |
| 8 | Variance options — variance = NULL, "se", "ci" | covered — `XH-15` to `XH-20`, `XN-09`, `XN-10`, and `XB-05` to `XB-10` and `XB-14` for the column width, wrapping and row height each option sets. From the house style, `XY-07`, `XY-10`, `XY-11` and `XY-16` |
| 9 | show_n and show_eff_n — the columns appear and disappear | covered, under the renamed arguments — `XS-05` for `show_ess`, `XS-08` for the removed `N` column, `XE-07` for a call still passing `show_n` or `show_eff_n` |
| 10 | Suppression — pub_type = "external" and "internal", warning class | **N/A.** `pub_type` is removed, so neither mode exists to test. `XE-07` asserts the unused-argument error on a call that still passes it, and the `XW` rows carry the single `min_eff_n` floor that replaces both modes |
| 11 | Error paths — non-survey object, var not found, a collection | covered — `XE-10` (non-survey), `XE-08` (a collection), `XE-01` to `XE-16` for the rest, including `XE-12` to `XE-15` for a design column named in `vars` or in `banner` and `XE-16` for a call whose every variable is all-NA. The `var not found` case is unchanged by this work, and its existing block stays as it is |
| 12 | Numerical accuracy — cell percentages match surveycore::get_freqs() | covered — `XN-01` to `XN-10` |

### `test-export-topline.R`

| # | Template section | Status |
|---|---|---|
| 1 | Happy paths — a non-empty file with the expected sheet, all design types | covered — `TP-06`, `TP-09`, and the **Result structure** list |
| 2 | Multiple variables — every variable name appears in the workbook | covered — `TP-05`, `TP-08` |
| 3 | survey_collection wave columns — one column per wave | covered — `TC-01` to `TC-08`, and `TC-09` and `TC-10` for a variable all-NA in some waves or in every wave. `TY-09` and `TY-10` for the house style on a collection |
| 4 | var_type dispatch — SATA and battery blocks | covered — `TP-13` for the SATA shape, `TP-03` and `TP-04` for a battery group, and `TY-05`, `TY-06` and `TY-11` for the house style of each |
| 5 | Variance options — variance = NULL, "se", "ci" | **N/A.** This work gives `export_topline()` no change to what a cell holds — the house style of `TY-01` to `TY-11` changes its look alone — so `variance` renders exactly as it does today and no row here may assert otherwise. `TP-09` to `TP-12` hold that scope line. `TP-06a` runs `variance = "ci"` and asserts that the glossary carries no `Confidence intervals` entry: from spec v0.29.0 (gap 19) `variance` changes nothing in a topline workbook |
| 6 | show_n and show_eff_n — the columns appear and disappear | covered — `TP-10`, `TP-11` |
| 7 | Missing metadata warning — one warning listing every affected variable | **N/A.** `XV-06` covers the class and its message. This work extends the trigger to banner columns only, and `export_topline()` has no `banner` argument, so its own trigger is untouched. The check still reads the frequency frame, so a dropped all-NA variable is not named — `TW-03` asserts that |
| 8 | Error paths — non-survey object, var not found | covered — `TE-01` to `TE-05`. The `var not found` case is unchanged, as in crosstab section 11 |
| 9 | Edge cases — all-NA variable, single-row data, single-value variable | covered by the shared edge-case table — `XX-01` (single-row), `XX-03` (all-NA), `XX-04` (single-value), and `XX-14` to `XX-16` (an all-NA group item, an all-NA group, all-NA inside the domain) each run against `export_topline()` too. `TW-03` and `TW-04` carry the topline warnings of the all-NA drop. The note under that table names which rows are shared and which are crosstab-only |
| 10 | Numerical accuracy — the frequency frame matches surveycore::get_freqs() | covered — `TN-01` to `TN-04` |

**Totals: 22 sections, 19 covered, 3 N/A.** Two entries a reader might expect to
be N/A are not: crosstab section 7 and topline section 4 both gained a new
scenario, because no prior row asserted a block shape.

One title above differs from the template by one phrase. The template writes
topline section 10 around the name of an internal frame builder. This document
carries no internal name, so the title reads "the frequency frame" instead. The
section is the same one.

---

## What changes in observable behavior

Every scenario below traces to one of these.

**Both functions**

1. The reported effective N follows the design's in-scope rows and the value
   labels of the grouping column.
2. A base note appears from the design's `universe` metadata when the caller
   supplies none, under a unanimity rule for a multi-variable block.
3. A column whose `role` metadata marks it non-substantive is dropped from
   `vars` or `banner`, with a warning.
4. A workbook gains an `"About"` cover sheet. On a design restricted to a
   domain the sheet carries one more row, naming the restriction and the
   in-domain row count. A topline workbook's glossary carries the two
   sample-size entries and no other, at every `variance` value (spec v0.29.0,
   gap 19).
5. The variable classification call no longer raises a tidyselect deprecation
   warning.
6. Naming a column the design itself names — a weight, a cluster id, a stratum,
   an FPC, a replicate weight, or a twophase subset column — in `vars` or in
   `banner` is now an error. It wrote a table of design values before.
7. A variable with no non-missing value — an all-NA variable — is dropped from
   the output, and one warning, `surveyreports_warning_all_na_dropped`, names
   every dropped variable. A call whose every variable is all-NA aborts with
   `surveyreports_error_vars_all_na`. Before, such a variable wrote no block in
   `export_topline()` and an empty per-question sheet in `export_crosstab()`.
8. surveycore's all-NA warning, `surveycore_warning_all_na_freqs`, no longer
   reaches the caller.

**`export_crosstab()` only**

9. A percentage cell is a string carrying `%`, under a three-way rounding rule.
   A category nobody in a column chose reads `0%`, and a column where nobody
   answered the question, or it was never asked, reads `-`, in every block
   shape (spec v0.29.0, gap 17).
10. Two italic sample-size rows replace the per-response `N` column.
11. Every subgroup — banner level, interaction cell, missing-value level — is
    withheld when its effective N falls below `min_eff_n`.
12. Withheld subgroups are listed once, on the cover sheet.
13. Banner spanners read the variable label. A crossed group over a
    value-labelled banner follows the code order, as the banner's own group
    does (spec v0.29.0, gap 15).
14. The Total column takes a caller-supplied heading, has no spanner, and the
    `100%` row is gone. With no heading supplied, the default follows the
    design: `Total` when it is restricted to a domain, `Full Sample`
    otherwise.
15. `na.rm = FALSE` adds a missing-value response row and a missing-value banner
    column. An all-NA variable is still dropped under `na.rm = FALSE`, and
    surveycore's all-NA error, `surveycore_error_all_na`, does not reach the
    caller.
16. `variance` renders in the estimate cell or on its own row, under a legend.

**Both functions, from `feature/house-style`**

17. Every sheet of both workbooks takes the house style of spec 3.21: the
    base font, hidden gridlines, the navy title band, the heading fill, the
    zebra stripe, the rules, the alignment, the number formats, computed
    heights for the merged rows, the topline and About widths, and frozen
    label columns on a crosstab sheet. No cell value moves. The topline sheet
    takes it in the same PR (spec v0.29.0, gap 22).

---

## Reference oracle

| Oracle | Compared columns | Used for |
|---|---|---|
| `surveycore::get_effective_n(design)` | `n`, `n_eff` | the full-sample row of the sample-size block |
| `surveycore::get_effective_n(design, group = <col>)` | the group column, `n`, `n_eff` | every subgroup's sample-size cells, and every withholding decision |
| `surveycore::get_freqs(design, <var>)` | the first column (the level), `pct` | the level vocabulary a workbook renders, and the estimates it renders |
| `surveycore::get_freqs(design, <var>, variance = , conf_level = )` | `se`, the interval bounds | the bracketed statistic under `variance` |
| base R `paste0()` + `round()` | — | the **expected string** for a rendered cell, built independently of the package |

The two `get_effective_n()` calls are the primary oracle. `get_freqs()` is the
secondary oracle: it fixes the vocabulary the frames must share. A level string
returned by `get_effective_n()` must match the level string `get_freqs()`
returns for the same column, compared as `as.character(level)`.

**The string oracle matters.** A rendered percentage is now text, so a numerical
assertion compares the cell against a string the test builds itself:

```r
paste0(round(pct * 100, decimals), "%")
```

Do **not** build the expected string by calling the package's own formatter.
That compares the code to a copy of its own arithmetic, and it passes while
both are wrong.

**A trailing zero is dropped, by design.** `round()` gives the shortest
correct string, so a value of 41.01 at one decimal renders `41%` and not
`41.0%`. `decimals` is therefore a **maximum** precision, not a fixed one, and
a column can hold `41%` and `32.4%` side by side. That is the contract, so a
test that expects `41.0%` is asserting the wrong thing. Build the expected
string with `round()` and the two strings agree by construction.

surveycore must supply `get_effective_n()`. A surveycore build without it fails
these tests at load, not at an assertion. Confirm the installed version before a
run.

---

## Datasets

| Source | Purpose |
|---|---|
| `make_all_designs(seed = 42)` | every design type; structure, error, warning and cross-design rows |
| `make_survey_data(n = 200, n_psu = 20, n_strata = 4, seed = 123)` | a plain data frame, for a design built with non-default arguments |
| Package data — `anes_2024`, `gss_2024`, `ns_wave1`, `pew_jewish_2020` | not required by any row below. Real labels come from the inline fixtures instead, so the fixture and the assertion stay in one place |
| Edge case data | inline in the test block |

### The four subclasses

`.claude/rules/testing.md`, Cross-design testing, names four subclasses:
`survey_taylor`, `survey_replicate`, `survey_twophase` and `survey_nonprob`.

**Every cross-design row in this document is written against all four.**

`make_all_designs()` gains its fourth design, `nonprob`, as part of this work. A
run in which the generator returns three designs is a fail, not a partial pass:
the loops must report four. Check the count directly, so a silently short list
cannot pass a loop that iterates whatever it is given.

`survey_collection` does not inherit `survey_base`. It is not a column in the
cross-design matrix. It gets its own block, and that block applies to
`export_topline()` only.

### Inline fixtures

Build these in the test body. Do not add a parameter to `make_all_designs()` or
to `make_survey_data()`. Every design from `make_all_designs()` holds 200 rows,
so each fixture below is length 200.

**Each snippet is independent, and several rebuild the same column.** A
scenario applies only the snippets it names. So a scenario that does not name
the domain snippet runs on a design with no domain column, and a scenario that
does name it runs on a restricted one. `XH-08`, `XH-08a` and `XA-13` all turn
on that difference.

```r
# A labelled banner. The code and the label must differ, or the test proves
# nothing: a character column stores its own label.
d@data$gen <- c(rep(1, 180), rep(2, 20))
d <- surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2))
d <- surveycore::set_var_label(d, gen = "Gender")

# A partly labelled banner. Code 3 carries no label.
d@data$gen <- c(rep(1, 150), rep(2, 30), rep(3, 20))
d <- surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2))

# Two unlabelled codes.
d@data$gen <- c(rep(1, 100), rep(2, 50), rep(3, 50))
d <- surveycore::set_val_labels(d, gen = c(Male = 1))

# A value label whose code appears in no row.
d <- surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2, Other = 3))

# A duplicate value label: one label, two codes.
d <- surveycore::set_val_labels(d, gen = c(Male = 1, Female = 2, Female = 3))

# A second labelled banner, for the interaction rows.
d@data$reg <- c(rep(1, 120), rep(2, 80))
d <- surveycore::set_val_labels(d, reg = c(North = 1, South = 2))
d <- surveycore::set_var_label(d, reg = "Region")

# A banner with no variable label, for the missing-label warning.
d@data$nolab <- sample(c("x", "y"), 200, replace = TRUE)

# A factor banner whose level order is NOT alphabetical.
d@data$lik <- factor(
  sample(c("Low", "Medium", "High"), nrow(d@data), replace = TRUE),
  levels = c("Low", "Medium", "High")
)

# A banner with missing values, for the na.rm rows.
d@data$gen_na <- c(rep(1, 120), rep(2, 70), rep(NA, 10))
d <- surveycore::set_val_labels(d, gen_na = c(Male = 1, Female = 2))

# A variable with a response category almost nobody chose, for the
# rounding rule. One row in 200 is 0.5%; adjust until the rendered value
# sits below the decimals threshold under test.
d@data$rare <- c(rep("Agree", 199), "Prefer not to say")

# A domain-restricted design.
d@data[[surveycore::SURVEYCORE_DOMAIN_COL]] <- d@data$group == "A"

# All-NA columns, for the all-NA drop. The fixture already holds
# all_na_var, all-NA everywhere. A second one, for the several-variable rows:
d@data$all_na_2 <- NA_character_
# A SATA item and a battery item with no non-missing value. The group
# metadata of the generator stays on the column.
d@data$sata_a <- NA_integer_
d@data$bat_1 <- NA_integer_
# A column all-NA inside the domain only. Apply the domain snippet as well.
d@data$dom_na <- ifelse(d@data$group == "A", NA_character_, d@data$q1)

# A two-wave collection, for export_topline(). q3 is all-NA in one wave.
w_val <- make_all_designs(seed = 42)$taylor
w_val@data$q3 <- sample(c("Yes", "No"), nrow(w_val@data), replace = TRUE)
w_na <- make_all_designs(seed = 7)$taylor
w_na@data$q3 <- NA_character_
coll_na_first <- surveycore::as_survey_collection(w1 = w_na, w2 = w_val)
coll_na_second <- surveycore::as_survey_collection(w1 = w_val, w2 = w_na)

# Universe, role and dataset metadata.
d <- surveycore::set_universe(d, q1 = "Asked of all respondents")
d <- surveycore::set_var_extra(d, q2 = list(role = "free_text"))
d <- surveycore::set_dataset_metadata(d, survey_name = "Test Survey")
```

**Fixture caution for the twophase design.** A column assigned into a twophase
design must reach the rows the design tabulates. If an assignment into `@data`
does not carry through for that subclass, build the frame first, then construct
the design with the same constructor arguments the generator uses. Confirm the
column is present before asserting on it.

**Fixture caution for withholding.** With the default floor of 100, a 200-row
design withholds almost every subgroup. Most happy-path rows below therefore set
`min_eff_n = 0` so the table under test is fully rendered, and the withholding
rows set it deliberately. A row that forgets this asserts on a table that is not
there.

**Fixture caution for the floor on twophase (changed 2026-11-17,
`feature/crosstab-min-eff-n`).** The twophase design tabulates its phase-2 rows
only, about 60 percent of the 200. On the labelled `gen` fixture, `Male` keeps
107 of its 180 rows there, with an effective N of 99.2, so a floor of 100
withholds `Male` as well. A row that needs `Female` withheld and `Male` kept on
every design uses `min_eff_n = 50`: `Female` sits at an effective N of 18.1 or
less, and `Male` at 99.2 or more. A row that needs every subgroup kept uses a
floor below every subgroup's effective N on every design, such as
`min_eff_n = 10`. The default floor of 100 stays in the rows that test the
default itself.

---

## Per-function test plan

Every scenario carries an id. Read the **Designs** column as the list of design
types the scenario runs against.

### `export_crosstab`

#### Happy path — cell contents

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XC-01 | an estimate cell is a string carrying `%` | all four | `vars = q1`, `banner = group`, `min_eff_n = 0` | every estimate cell is character, and matches `^[0-9]+(\.[0-9]+)?%$` or one of the four special forms — `-`, `0%`, the floor string, the ceiling string. The decimal part is optional, because a value that rounds to a whole number drops it. **No estimate cell is numeric** | n/a |
| XC-02 | the rendered value matches the oracle | all four | the same call | each cell equals `paste0(round(pct * 100, 1), "%")` over the matching `get_freqs()` row, built in the test | exact string |
| XC-03 | `decimals` changes the rendered precision | all four | `decimals = 0`, then `2` | the same construction at `round(pct * 100, 0)` and `round(pct * 100, 2)` matches | exact string |
| XC-04 | a nonzero value that rounds to zero reads `<0.1%` | taylor | the `rare` fixture; `decimals = 1`, `min_eff_n = 0` | the cell for the rare category reads `<0.1%` | exact string |
| XC-05 | the floor string follows `decimals` | taylor | the same fixture at `decimals = 0`, then `2` | the cell reads `<1%`, then the actual rounded value, because at 2 places it no longer rounds to zero | exact string |
| XC-05a | a value below 100 that rounds to 100 reads `>99.9%` | taylor | a fixture where one category is held by all but 3 of 10,000 rows; `decimals = 1`, `min_eff_n = 0` | the cell reads `>99.9%`. **No cell in the sheet reads `100.0%`** | exact string |
| XC-05b | the ceiling string follows `decimals` | taylor | the same fixture at `decimals = 0`, then `2` | the cell reads `>99%`, then the actual rounded value, because at 2 places it no longer rounds to 100 | exact string |
| XC-06 | a true zero reads `0%` | taylor | a banner column where the question **was** answered — the `get_freqs()` rows for that column carry `n > 0` — and the estimate for one response category is exactly 0. **The category's own row in that column is absent or has `n = 0`** (spec v0.29.0, gap 17). Build it inline: a variable whose category `Rare` is held only by rows in one level of the banner, so every other level answered and nobody there chose `Rare` | the cell reads `0%`, not `<0.1%` and not `-`. A true zero rounds to a whole number, so it drops its decimal like any other. An implementation that tests the cell's own row alone writes `-` here and fails | exact string |
| XC-06a | a true zero reads `0%` in a battery block too | taylor | a battery block, `vars = c(bat_1, bat_2, bat_3)`, `min_eff_n = 0`. Inline: one response value of `bat_1` is held only by rows of one banner level, so another level answered `bat_1` and nobody there chose that value. `bat_2` is set to `NA` on every row of a third level, so that level was never asked `bat_2` | the `bat_1` cell for the value nobody chose reads `0%`. Every `bat_2` cell in the never-asked column reads `-`. The rule is the same in every block shape — spec 3.3, gap 17 | exact string |
| XC-07 | a cell with no rows reads `-` | taylor | a banner column with no non-missing answers to the question, so `get_freqs()` returns **a row whose `n` is 0** | that cell reads `-`, not `0%`. Row presence alone must not drive the cell: the oracle here has a row, and the rule is `nrow(rows) > 0 && rows$n > 0`. The same value's cell in a column that has answers reads a percentage | exact string |
| XC-07a | a SATA item never asked reads `-`, and an item nobody chose reads `0%` | taylor | a SATA block where one item was never put to one banner column — every row of that item in that column is `NA` — beside an item that column was asked and nobody chose — its rows there hold only the not-chosen value, with `n > 0` | **the never-asked cell reads `-` and the nobody-chose cell reads `0%`.** No cell in the block is blank. **Changed in v0.24.0 (spec v0.29.0, gap 17):** this row asserted `-` for both cells, and an implementation that still writes `-` for the nobody-chose cell fails it now. It also pins that the crosstab writes no blank, so a later implementer does not restore the topline's blank-for-never-asked form | exact string |
| XC-08 | the special forms are distinguishable in one table | taylor | a fixture producing all four in the same block | the block holds `<0.1%`, `>99.9%`, `0%` and `-` in different cells, and a plain percentage elsewhere. This is the row that proves the rule separates every form rather than collapsing any pair | exact string |

#### Happy path — sample-size rows

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XS-01 | two sample-size rows are written by default | all four | `vars = q1`, `banner = group`, `min_eff_n = 0` | rows labelled `Unweighted sample size` and `Effective sample size` appear directly under the heading row, in that order | n/a |
| XS-02 | both rows are italic and smaller than the body | all four | the same call | the two label cells and their data cells carry an italic font one point smaller than an estimate cell in the same block. Read the style, not the value | n/a |
| XS-03 | the counts match the oracle | all four | the same call | each column's unweighted cell equals `get_effective_n(d, group = <banner>)$n` for that level, exactly. The effective cell equals `round(n_eff, 1)` over the same oracle row: the cell is written at one decimal, so the oracle is rounded to one decimal before the comparison. An unrounded oracle can differ from the cell by up to `0.05`, seven orders above the tolerance, and the row then fails on correct code | exact for n; 1e-8 for the rounded n_eff |
| XS-04 | the full-sample column carries the design's counts | all four | `show_total = TRUE` | the Total column's unweighted cell equals `get_effective_n(d)$n`, exactly. Its effective cell equals `round(get_effective_n(d)$n_eff, 1)`, rounded for the reason `XS-03` gives | exact for n; 1e-8 for the rounded n_eff |
| XS-05 | `show_ess = FALSE` removes only the second row | all four | `show_ess = FALSE` | the `Unweighted sample size` row is present; no row is labelled `Effective sample size` | n/a |
| XS-06 | `sample_size_display = "bottom"` moves both rows | all four | `sample_size_display = "bottom"` | both rows appear after the last estimate row and before any footnote; no sample-size row appears above the estimates | n/a |
| XS-07 | `sample_size_display = "none"` removes both | all four | `sample_size_display = "none"` | neither label appears anywhere in the sheet | n/a |
| XS-08 | no `N` column is written | all four | any call | no heading cell reads `N`, and the last data column is a banner level, not a count. `show_n` is gone — `XE-07` covers the argument itself | n/a |
| XS-09 | the counts ignore the tabulated variable | all four | a variable with 60 of 200 rows missing; `min_eff_n = 0` | the unweighted cell equals the design's in-scope row count, **not** the sum of the response rows below it. Assert the response rows total less, so the contract is visible | exact |
| XS-10 | a battery block leaves the second label column blank | all four | `vars = c(bat_1, bat_2, bat_3)` | the sample-size rows carry their label in column A and an empty cell in column B | n/a |

#### Happy path — withholding

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XW-01 | a subgroup below the floor loses its column | all four | the labelled `gen` fixture (180 Male, 20 Female); `banner = gen`, `min_eff_n = 50` | **the `Female` heading and its cells are absent from the sheet.** Assert absence, not success. A success-only assertion passes while the column is still written | n/a |
| XW-02 | the surviving column is unaffected | all four | the same call | the `Male` column's estimates equal the same call at `min_eff_n = 0` | exact string |
| XW-03 | the spanner span shrinks | all four | the same call | the `Gender` spanner spans one column, not two | n/a |
| XW-04 | `min_eff_n = 0` withholds nothing | all four | the same fixture, `min_eff_n = 0` | both columns are present; no withholding warning is raised | n/a |
| XW-05 | the floor is on effective N, not raw N | all four | a design whose weights give a subgroup a raw n above the floor and an effective N below it | the column is withheld. This is the row that proves the raw-N test is gone | n/a |
| XW-06 | an interaction cell below the floor loses its column | all four | labelled `gen` and `reg`; `interactions = list(c("gen", "reg"))`, `min_eff_n` set so some crossed cells fall below | the below-floor crossed headings are absent; the surviving ones are present. **This behavior did not exist before** | n/a |
| XW-07 | a withheld interaction cell is listed with its parents | all four | the same call | the cover sheet's withheld block names the crossed subgroup, not only the banner levels. Each line sits in column B, with `Not shown` in column A on every line, not on the first line only (spec 3.14, gap 9c) | n/a |
| XW-08 | the withheld list reports the effective N | all four | any withholding call | each line names the subgroup, its banner variable and its effective N. **The line does not report a raw N** — that was the confusion in the old footnote. The wording is fixed by spec 3.14 (gap 8): `"<level>" (<banner_var>) withheld: effective sample size <n_eff>, below the minimum of <min_eff_n>.` Build the expected line in the test with `formatC(n_eff, format = "f", digits = 1)` over the oracle and `format(min_eff_n, scientific = FALSE, trim = TRUE)`. A crossed cell's `<banner_var>` is the column names joined by ` × ` | exact string |
| XW-09 | withholding is reported once, not per table | all four | `vars = c(q1, q2)`, `withheld_note = "once"` | the withheld list appears on the cover sheet and appears under neither table | n/a |
| XW-10 | `withheld_note = "every"` writes it under each table | all four | the same call with `"every"` | each question block ends with the same lines; the cover sheet's withheld block is absent. The glossary's `Why a column is missing` entry is present and states the minimum as a number; no cell of the `About` sheet holds `listed above` — `XA-05b` | n/a |
| XW-11 | `withheld_note = "none"` writes it nowhere | all four | the same call with `"none"` | no withheld line appears in any sheet. The console warning still fires — `XV-03`. The glossary entry states the minimum, as in `XW-10` | n/a |
| XW-12 | a withheld column is not a blank column | all four | any withholding call | the sheet has one fewer data column than the same call at `min_eff_n = 0`. Assert the column count, so a blank-column implementation fails | n/a |
| XW-13 | a subgroup at the floor exactly stays published | all four | the labelled `gen` fixture; `banner = gen`, and `min_eff_n` set to the `Female` level's own effective N from the oracle, so the two are equal | the `Female` heading and its cells are present, and no withheld line names that level. The test is strictly less-than, so a `<=` implementation withholds the column and fails this row. Every other `XW-` row sits clear of the floor, so this is the only row that catches the boundary | n/a |

#### Happy path — headings, Total column, missing data, variance

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XH-01 | a banner spanner reads the variable label | all four | `gen` labelled `Gender`; `banner = gen` | the spanner reads `Gender`; no spanner reads `gen` | exact string |
| XH-02 | a banner with no variable label falls back to the name | all four | `banner = nolab` | the spanner reads `nolab`, and the missing-label warning fires — `XV-06` | exact string |
| XH-03 | an interaction spanner reads both labels | all four | labelled `gen` and `reg`; `interactions = list(c("gen", "reg"))` | a spanner reads `Gender × Region`; none reads `gen × reg` | exact string |
| XH-04 | interaction levels read value labels | all four | the same call | a crossed heading reads `Male × North`; none reads `1 × 1` | exact string |
| XH-05 | an interaction over a factor banner keeps its order | all four | the `lik` factor fixture crossed with `reg` | the crossed headings follow `Low`, `Medium`, `High` within each `reg` level; they are **not** sorted `High`, `Low`, `Medium` | n/a |
| XH-05a | an interaction over a value-labelled banner keeps code order | all four | labelled `gen` (`Male = 1`, `Female = 2`) and `reg` (`North = 1`, `South = 2`); `banner = c(gen, reg)`, `interactions = list(c("gen", "reg"))`, `min_eff_n = 0`. `gen` is numeric codes with value labels, not a factor | the `Gender` group reads `Male`, `Female`, in that order. The crossed headings follow the same code order, `gen` varying fastest within each `reg` level: on this fixture `Male × North`, `Male × South`, `Female × South`. `Female × North` holds no row, so it has no column. Build the expected order in the test from the codes, less any crossed cell with no rows, and compare as an ordered character vector. **New in v0.24.0 (spec v0.29.0, gap 15).** An implementation that turns the labels into text sorts them alphabetically and writes `Male × North`, `Female × South`, `Male × South`, so it fails | exact string |
| XH-06 | a factor banner keeps its column order | all four | `banner = lik` | the headings read `Low`, `Medium`, `High`, in that order | n/a |
| XH-07 | sheet tabs keep the variable name | all four | `layout = "per_question"`, `vars = q1` with a long variable label | a sheet is named `q1`; no sheet is named for the label | exact string |
| XH-08 | the Total column takes `total_label` | all four | **a design with no domain column**; the default, then `total_label = "General Population"` | the heading reads `Full Sample`, then `General Population`. The `Full Sample` half holds only while the design carries no domain column, which is why the input names that condition. `XH-08a` carries the restricted case | exact string |
| XH-08a | a restricted design defaults to `Total` | all four | the domain snippet applied; `total_label` not set; `banner = gen`, `min_eff_n = 0`; then the same call on the same design without the domain column | with the domain column the heading reads `Total` and no heading reads `Full Sample`; without it the heading reads `Full Sample`. Run both and compare, so an implementation that hard-codes either string fails | exact string |
| XH-08b | a supplied `total_label` wins on a restricted design | all four | the domain snippet applied; `total_label = "Registered Voters"` | the heading reads `Registered Voters`, and it reads neither `Total` nor `Full Sample`. The restriction does not overrule the caller | exact string |
| XH-09 | the Total column has no spanner | all four | `show_total = TRUE` | the spanner cell above the Total heading is empty | n/a |
| XH-09a | `show_total = FALSE` removes the group | all four | `show_total = FALSE`, `banner = gen`, `min_eff_n = 0`; then the same call at `TRUE` | no heading reads `total_label` and none reads `Full Sample`; no column group is the total group; the sheet holds one column group fewer than the same call at `TRUE`. Compare the two column counts in the block, so an empty-column implementation fails. **Run on the single-response route alone**, and state the reason in the block description. The column groups are built before the block preamble and reach the header writer unread, so the three render routes cannot differ on this. `XM-14` states the opposite case for SATA and battery, where the routes do differ and a second row is required | n/a |
| XH-10 | no `100%` row is written | all four | any call | no cell in the sheet holds the string `100%` | n/a |
| XH-11 | `na.rm = FALSE` adds a response row | all four | a variable with missing values; `na.rm = FALSE`, `min_eff_n = 0` | a response row is labelled `No answer`; the same call at `na.rm = TRUE` has one fewer row | n/a |
| XH-12 | `na.rm = FALSE` adds a banner column | all four | `banner = gen_na`, `na.rm = FALSE`, `min_eff_n = 0` | a column heading reads `No answer` | n/a |
| XH-13 | `na_label` renames both | all four | `na.rm = FALSE`, `na_label = "Skipped"` | the response row and the banner heading both read `Skipped` | exact string |
| XH-14 | a missing-value banner column faces the floor | all four | `banner = gen_na`, `na.rm = FALSE`, `min_eff_n = 100` | the `No answer` column is absent, and the withheld list names it | n/a |
| XH-15 | `variance = "se"` writes a second line in the cell | all four | `variance = "se"`, default display | each estimate cell holds the percentage and a parenthesised value; the parenthesised value equals `paste0("(", round(se * 100, 1), "%)")` over the oracle. The `%` is required: one `%` per number | exact string |
| XH-16 | `variance = "ci"` writes the bounds | all four | `variance = "ci"` | the parenthesised value equals `paste0("(", round(ci_low * 100, 1), "% \u2013 ", round(ci_high * 100, 1), "%)")` over the oracle: one `%` per bound, and the separator is an en-dash (U+2013) with one space on each side. A hyphen-minus separator fails this row | exact string |
| XH-16a | a bound is printed as surveycore returns it, unclipped | taylor | `variance = "ci"`, `min_eff_n = 0`, and a fixture with a category held by 2 of 300 rows | the lower bound equals `round(ci_low * 100, 1)` from the oracle and **is negative** — the cell reads a negative percentage. Assert the printed value against the oracle, not against 0. A clipped implementation fails this row | exact string |
| XH-17 | `variance_display = "row"` writes its own row | all four | `variance = "se"`, `variance_display = "row"` | the sheet has twice as many estimate rows; the estimate cells hold no parenthesis | n/a |
| XH-18 | a legend row appears only under `variance` | all four | `variance = NULL`, then `"se"`, then `"ci"` | no legend row; `Percentages; standard error in parentheses.`; `Percentages; 95% confidence interval in parentheses.` | exact string |
| XH-19 | the legend names a non-default `conf_level` | all four | `variance = "ci"`, `conf_level = 0.9` | the legend names 90%, not 95% | exact string |
| XH-20 | a `-` cell carries no variance | all four | `variance = "se"` and a cell with no rows | that cell reads `-` alone, with no parenthesis | exact string |

#### Happy path — question type dispatch

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XD-01 | a SATA block and a battery block each render in their own shape | all four | one call over a SATA group, then one over a battery group; `banner = gen`, `min_eff_n = 0` | **the two block shapes differ, and each matches its own contract.** The SATA block holds one label column, headed `Item`, and one data row per item. The battery block holds two label columns, headed `Item` then `Response`, and one data row per response value within each item, so it is one column wider and has more rows than the SATA block over the same number of variables. Assert the label column count, the label headings and the row count for each block. `XS-10` asserts one cell of the battery shape and `XC-07a` one SATA cell; neither asserts the shape, so this row is not covered by either | n/a |

#### Happy path — the block row order

The rows above assert single elements of a block: `XS-01` places the two
sample-size rows under the heading row, `XH-18` asserts the legend appears only
under `variance`, `XM-01` asserts the base note. None of them asserts the whole
sequence, so a pair of rows written in the wrong order passes every one of them.

Both rows below switch on every optional element at once — a caller base note,
`variance`, `show_ess = TRUE`, and `withheld_note = "every"` over a floor that
withholds one subgroup — so the full sequence is present. They differ in
`sample_size_display` alone, which is the argument that moves rows inside a
block.

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XR-01 | the block row order under `sample_size_display = "top"` | all four | `vars = q1`, `banner = gen` on the labelled `gen` fixture (180 Male, 20 Female), `base_notes = c(q1 = "Base: all adults")`, `variance = "se"`, `show_ess = TRUE`, `withheld_note = "every"`, `min_eff_n = 50` so `Female` is withheld and `Male` survives, `layout = "per_question"` so the sheet holds one block | read column A from the block's first row through its last written row, and compare it against an expected ordered character vector: the question text, the base-note text, the legend text, one empty element for the spanner row, `Response`, `Unweighted sample size`, `Effective sample size`, then one element per response value in the oracle's order, then one element per withheld line. Assert as an **ordered character vector**, so a transposed pair fails. Build the response values from `get_freqs()` and the withheld lines from the wording `XW-08` fixes. An unwritten cell reads back as `NA` and not `""`; normalise the two before the comparison, so a blank-against-`NA` difference does not decide the row | exact string |
| XR-02 | the block row order under `sample_size_display = "bottom"` | all four | the same call at `sample_size_display = "bottom"` | the same construction with the two sample-size labels moved below the data: the question text, the base-note text, the legend text, one empty element, `Response`, then one element per response value, then `Unweighted sample size`, `Effective sample size`, then one element per withheld line. Assert as an **ordered character vector**. The two rows together pin the one argument that moves rows inside a block | exact string |

**What these two rows leave to others.** `sample_size_display = "none"` stays
with `XS-07`, which asserts that neither label appears anywhere in the sheet.
The interleaved variance rows stay with `XH-17`, which runs
`variance_display = "row"` and counts the estimate rows. Both rows above run the
default cell display, so their data rows are one per response value and the
expected vector stays readable.

#### Happy path — sheet properties

These rows read the sheet's stored presentation, not a cell value. Follow
`XS-02`: resolve the style and compare it against another cell's style in the
same workbook, rather than against a literal, wherever the workbook holds a
contrasting cell.

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XB-01 | the column widths are the stated ones | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`; then the same call with `vars = c(bat_1, bat_2, bat_3)` | the stored width of the label column is `44` and the stored width of every data column is `12`. On the battery sheet, column A is `44`, column B, the `Response` label column, is `20`, and every data column is `12`. The battery call is the half that fails an implementation that sets column B to `44` or to `12`. **Compare the integer part.** openxlsx2 1.28 adds `0.711` to a set width: a width set to `44` is stored and read back as `44.711`, and `12` as `12.711`. An exact comparison fails on correct code, and so does `round()`, which reads `45` and `13` | the integer part, `floor()`, of the stored width |
| XB-02 | the widths do not follow the label text | all four | two calls on the same design, one with short response labels and one with labels several times longer; nothing else differs | the two workbooks give the **same** column widths, compared column by column. This is the claim the fixed-width rule rests on: a width that followed the text would move with the labels and every committed snapshot would move with it. An auto-fit implementation fails this row and passes `XB-01` | the integer part, `floor()`, of the stored width, as in `XB-01`. Both workbooks store `w + 0.711`, so the stored values are also equal |
| XB-03 | the label column and the heading row wrap, and the heading row is taller | all four | the same call | the label column's cells and the heading row's cells resolve to a wrapping alignment; an estimate cell in the same block resolves to a non-wrapping one. The heading row's stored height is `30`; a data row in the same block carries no height of its own. **From `feature/house-style` (spec 3.21):** the estimate cell wraps too, and every row carries a height — `XY-07` and `XY-15` replace those two halves. That PR rewrites this block to assert the wrap of the label column and the heading row alone. **Changed in v0.24.0 (spec v0.29.0, extra 1):** the heights stand after `feature/house-style`. The heading row stays `30`, and a data row still carries no height of its own. Only the wrap half of the estimate cell changes, and `XY-07` holds it. That PR rewrites this block to drop the non-wrapping estimate cell alone | n/a |
| XB-04 | the freeze pane follows `sample_size_display` | all four | `sample_size_display = "top"`, then `"bottom"` | under `"top"` the sheet carries a freeze pane, and its horizontal split sits below the last sample-size row, so the question text, the spanner, the heading row and both count rows stay in view. Under `"bottom"` the sheet carries **no** freeze pane. Assert the absence, not only the presence. Unchanged by `feature/house-style`, which adds the frozen columns — `XY-18` to `XY-20` | n/a |
| XB-05 | an interval widens every data column at the default `decimals` | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`, `variance = "ci"`, default `decimals`; once with `variance_display = "cell"` and once with `"row"` | under both displays the stored width of every data column is `17`, which is `15 + 2 * 1`, and the label column stays `44`. The `"row"` call is the half that fails an implementation keying the width on the display rather than on `variance` | the integer part, `floor()`, of the stored width, as in `XB-01` |
| XB-06 | the interval width follows `decimals` | all four | the `XB-05` call under `variance_display = "cell"`, once with `decimals = 0L` and once with `decimals = 2L` | the stored width of every data column is `15` at `decimals = 0L` and `19` at `decimals = 2L`. The two calls give different widths, so an implementation that fixes the width at 17 fails | the integer part, `floor()`, of the stored width, as in `XB-01` |
| XB-07 | a standard error keeps the width of 12 | all four | the `XB-05` call with `variance = "se"`, under `variance_display = "cell"` and then `"row"` | under both displays the stored width of every data column is `12` | the integer part, `floor()`, of the stored width, as in `XB-01` |
| XB-08 | an estimate cell wraps when the variance shares its cell | all four | the `XB-05` call under `variance_display = "cell"`, then the same call with `variance = "se"` | under both `variance` values, every data cell of every estimate row resolves to a wrapping alignment. A data cell of a sample-size row in the same block resolves to a non-wrapping one, which is the contrast the row rests on. Read the resolved alignment, not the cell text — `XA-12` and `XS-02` give the pattern. Assert every estimate row, so a run that wraps the first row and no other fails | n/a |
| XB-09 | an estimate row is 30 points tall when the variance shares its cell | all four | the two calls of `XB-08` | under both `variance` values, the stored height of every estimate row is `30`. A sample-size row in the same block carries no height of its own. Assert every estimate row. **From `feature/house-style` (spec 3.21.6):** every estimate row with the interval in the cell is at least `31`, and the sample-size rows are `18`. That PR rewrites this block to those values; `XY-16` holds them. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this block stands unchanged after `feature/house-style`. The estimate row stays `30`, and the sample-size row stores no height | n/a |
| XB-10 | no wrap and no estimate-row height without a second line | all four | the `XB-05` call with `variance = NULL` and `variance_display = "cell"` stated, then the `XB-05` call with `variance = "ci"` and `variance_display = "row"` | in both calls, every data cell of an estimate row resolves to a non-wrapping alignment, and no estimate row carries a height of its own. In the `"row"` call the variance rows carry no height either. `variance_display = "cell"` alone does not switch the rules on — `variance` must be set too. **Retired by `feature/house-style` (spec 3.21):** every estimate cell wraps and every row carries a height under every argument value. That PR deletes this block, and `XY-07` and `XY-16` assert the new rule. The id stays with `feature/crosstab-variance-strings`, which writes it first. **Changed in v0.24.0 (spec v0.29.0, extra 1):** the block is no longer deleted. `feature/house-style` rewrites it to assert the height half alone: in both calls no estimate row and no variance row carries a height of its own. The wrap half goes, because every estimate cell wraps — `XY-07` | n/a |
| XB-11 | the stacked sheet takes its freeze pane from its first block | all four | `layout = "stacked"`, `vars = c(q1, q2)`, `banner = gen`, `min_eff_n = 0`, `base_notes = c(q1 = "Base: all adults", q2 = "Base: all adults")`, `variance = NULL`, `sample_size_display = "top"`, `show_ess = TRUE`. The first block then holds the question text in row 1, the base note in row 2, the spanner in row 3, the heading row in row 4, and the two sample-size rows in rows 5 and 6 | the `"Crosstab"` sheet carries one freeze pane, with its top-left cell at **`A7`**, the first data row of the first block. It is **not** at the first data row of the second block, which is where the pane falls when each block resets it. Read it after `openxlsx2::wb_load()` with `wb$worksheets[[match("Crosstab", wb$get_sheet_names())]]$freezePane`. Measured on openxlsx2 1.28: that field holds the `<pane>` XML as one string, `""` when the sheet has no pane, and a second `wb_freeze_pane()` call on the same sheet replaces the first. Assert that the string holds `topLeftCell="A7"` and `ySplit="6"`. **From `feature/house-style` (spec 3.21.3):** the sheet holds no battery, so the pane also freezes column A. The string then holds `topLeftCell="B7"`, `ySplit="6"` and `xSplit="1"`, and that PR rewrites this block to it | exact string |
| XB-12 | the stacked sheet keeps its pane when the first variable is dropped | all four | the `XB-11` call with `vars = c(all_na_var, q1)` and `base_notes = c(q1 = "Base: all adults")` | `surveyreports_warning_all_na_dropped` fires once and names `all_na_var`; assert the class alone, because `XV-14` snapshots it. The dropped variable writes nothing: no cell of the `"Crosstab"` sheet holds `all_na_var`. The `q1` block starts at row 1, with its question text in row 1, the base note in row 2, the spanner in row 3, the heading row in row 4 and the two sample-size rows in rows 5 and 6. The sheet carries one freeze pane, at the position `XB-11` gives for a first block of this shape: read it as `XB-11` does, and assert that the string holds `topLeftCell="A7"` and `ySplit="6"`. An implementation that keeps `all_na_var` in the render loop moves the cursor past row 1 before the `q1` block, so `q1` sets no pane, and the row fails. **From `feature/house-style`:** as `XB-11`, the string holds `topLeftCell="B7"`, `ySplit="6"` and `xSplit="1"` | exact string |
| XB-13 | a stacked sheet that holds a battery widens column B | all four | `layout = "stacked"`, `vars = c(q1, bat_1, bat_2, bat_3)`, `banner = gen`, `min_eff_n = 0`, `variance = NULL` | on the `"Crosstab"` sheet, column A is `44`, column B is `20`, and every column to the right of B that holds data is `12`. Column B is a data column of the `q1` block and the `Response` label column of the battery block, and it takes the larger width. The battery block's `Response` label cells in column B resolve to a wrapping alignment. The `q1` block's estimate cells in column B resolve to a non-wrapping one. **From `feature/house-style` (spec 3.21.3):** every estimate cell wraps, so the `q1` cells in column B wrap too. That PR rewrites this block to assert the widths and the battery wrap alone | the integer part, `floor()`, of the stored width, as in `XB-01`; n/a for the alignment |
| XB-14 | column B takes the interval width when that is larger | all four | the `XB-13` call with `variance = "ci"` and `variance_display = "cell"`, once with `decimals = 1L` and once with `decimals = 3L`; then a per-question call with `vars = c(bat_1, bat_2, bat_3)`, `variance = "ci"` and `decimals = 3L` | on the stacked sheet, column B is `20` and every other data column `17` at `decimals = 1L`. At `decimals = 3L` column B and every other data column are `21`, which is `15 + 2 * 3`. On the per-question battery sheet column B is a label column only, so it is `20`, and every data column is `21` | the integer part, `floor()`, of the stored width, as in `XB-01` |

#### Happy path — house style

These rows check the saved workbook against the tables of spec 3.21. Each
row saves the file, loads it with `openxlsx2::wb_load()`, and reads the stored
style of each named cell: font name, size, bold, italic and colour; fill;
the four borders, each as style and colour; horizontal and vertical alignment,
wrap and indent; number format. It also reads the merged ranges, the row
heights, the column widths, the sheet view and the freeze pane. Read the
stored file, never the workbook still in memory. Unlike the `XB-` rows, these
rows compare against literals, because the literal is the contract.

**Test helpers.** `tests/testthat/helper-house-style.R` holds the readers:
one that resolves a cell's stored style to a named list, one for a row's
stored height, and one for the pane string. It also holds
`expected_height()`, the formula of spec 3.21.6 written again from the spec.
A row whose height depends on text compares the stored height with
`expected_height()`, and never with the package's own `.build_row_height()`.
The fixed heights are literals: 21, 18, 34, 19, 31 and 17.

**Changed in v0.24.0 (spec v0.29.0, extra 1).** Only the merged rows follow
the text: the title, base-note, legend, withheld, spanner and topline item
heading rows. The literals are now the minimums 21, 18, 34 and 19 of those
rows, and the fixed `30` of the crosstab heading row and of an estimate row
with the interval in the cell. Every other row stores no height. The row
reader returns `NA` for a row with no stored height, and a row asserts that
`NA`. The heights 31 and 17 no longer occur.

**Colours are stored as ARGB.** Spec `#1F3864` reads back as `FF1F3864`.
Compare the stored string.

**Every row runs on all four designs**, with `make_all_designs(seed = 42)`,
and labels each assertion with the design name. Most rows also set
`min_eff_n = 0`, so every column is written. The style does not depend on the
design, so a failure on one design alone points at the render path, not at
the style.

The "single, SATA and battery call" is
`vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3)`, `banner = gen`
on the labelled `gen` fixture, `min_eff_n = 0`. On the per-question layout it
writes three question sheets, one per block shape.

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XY-01 | the base font and the gridlines | all four | the single, SATA and battery call; `layout = "per_question"`, then `"stacked"` | the workbook's first font entry is Calibri, size 11, colour `FF000000`, and holds no `scheme` element. On every sheet, `About` included, the sheet view holds `showGridLines="0"` | exact string |
| XY-02 | the title row is a navy band | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0` | `A1` is Calibri 12, bold, colour `FFFFFFFF`, a solid fill `FF1F3864`, horizontal left, vertical center, indent 1, wrap on. `A1` to the block's last column is one merged range, and every cell of it carries the fill | exact string |
| XY-03 | the base-note and legend rows | all four | the `XY-02` call with `base_notes = c(q1 = "Base: all adults")` and `variance = "se"` | rows 2 and 3 are each one merged range across the block. Their cells are Calibri 10, italic, colour `FF404040`, no fill, left, center, wrap on | exact string |
| XY-04 | the spanner row | all four | `vars = q1`, `banner = c(gen, reg)` on the labelled `gen` and `reg` fixtures, `min_eff_n = 0` | each labelled spanner is merged across its group's columns. Every cell of it is Calibri 11, bold, colour `FF1F3864`, fill `FFC8D4E6`, center, center, wrap on. The spanner cells over column A and over the Total column hold no fill | exact string |
| XY-05 | the heading row | all four | the `XY-04` call | every heading cell is Calibri 11, bold, colour `FF1F3864`, fill `FFDDE5F0`, wrap on, vertical center, with a bottom border `medium` `FF1F3864`. The `Response` cell is horizontal left; every data heading is horizontal center | exact string |
| XY-06 | the sample-size rows | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`; then `show_ess = FALSE`; then `sample_size_display = "bottom"` | the label cells are Calibri 10, italic, colour `FF404040`, no fill, left, center, wrap off. The number cells hold numbers, in the same font, right, center, wrap off. The unweighted row's format is `#,##0` and the effective row's `#,##0.0`. Under `"top"` every cell of the last sample-size row has a bottom border `thin` `FF1F3864`: the effective row, or the unweighted row under `show_ess = FALSE`. Under `"bottom"` no cell has a navy bottom border, and the last sample-size row carries the block box's bottom | exact string |
| XY-07 | the label and estimate cells | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`; `variance = NULL`, then `"se"` under `variance_display = "row"` | every response label cell is Calibri 11, regular, colour `FF000000`, left, center, wrap on. Every estimate cell is Calibri 11, regular, colour `FF000000`, right, center, wrap on, under both calls. The wrap holds with no variance, which is the change from `XB-10` | exact string |
| XY-08 | the zebra stripe, single and SATA | all four | the single, SATA and battery call, per-question | on the `q1` sheet, response rows 2, 4 and so on, counted from the first response row, carry fill `FFEDF1F8` in every block column; rows 1, 3 and so on carry no fill. The title, note, spanner, heading and sample-size rows carry no stripe fill. The SATA sheet follows the same rule over its item rows | exact string |
| XY-09 | the battery block | all four | the same call, the battery sheet | every row of item 2 carries fill `FFEDF1F8` in every block column; the rows of items 1 and 3 carry none. Column A holds each item label on the item's first row only, Calibri 11, bold, colour `FF000000`, left, top, wrap on. Column A of the item's other rows is empty. No merged range lies in column A below the heading row. The `Response` cells in column B are Calibri 11, regular, left, center, wrap on | exact string |
| XY-10 | the interval sits on a second line in the cell | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`, `variance = "ci"`, `variance_display = "cell"` | each estimate cell holds rich text of two runs. Run 1 is the estimate string, Calibri, size 11, colour `FF000000`. Run 2 is a line break followed by the interval string, Calibri, size 9, colour `FF595959`. Read the runs from the stored cell XML | exact string |
| XY-11 | the variance row | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`, `variance = "se"`, `variance_display = "row"` | every data cell of a variance row is Calibri 9, regular, colour `FF595959`, right, center, wrap on. Each variance row carries the same stripe fill as the estimate row above it: both striped, or both not | exact string |
| XY-12 | the block box | all four | `vars = q1`, `banner = gen`, `min_eff_n = 50`, `withheld_note = "every"`, so one withheld line is written; then the same call at `sample_size_display = "bottom"` | every title-row cell has a top border `thin` `FF7F7F7F`. Column A has a left border of that style on every row from the title row to the last table row, and the block's last column a right border. Every cell of the last table row has a bottom border of that style: the last response row, then the last sample-size row under `"bottom"`. The withheld line's cells carry no border | exact string |
| XY-13 | a navy rule at the left edge of each column group | all four | `vars = q1`, `banner = c(gen, reg)`, `interactions = list(c("gen", "reg"))`, `min_eff_n = 0` | the first column of each group — Total, `Gender`, `Region` and the crossed group — has a left border `medium` `FF1F3864` on every row from the spanner row to the last table row. No other column holds a left `medium` border. No response row holds a bottom border, except the last row's box bottom | exact string |
| XY-14 | the withheld lines under a block | all four | the first call of `XY-12` | each withheld line sits directly under the last table row, as one merged range across the block. Its cells are Calibri 10, italic, colour `FF404040`, no fill, left, center, wrap on | exact string |
| XY-15 | the merged rows follow the text, and no other row does | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`, `base_notes = c(q1 = "Base: all adults")`. Set a variable label of about 150 characters on `q1` and one of about 60 characters on `gen` | the title row equals `expected_height()` for the label at the block width, 12 pt, bold, and is more than 21. The base-note row is 18. The spanner row equals the larger of 34 and `expected_height()` for the `gen` label at its merged width, 11 pt, bold. The heading row is 30. The sample-size rows and the response rows store no height. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted a height on every row, with the heading row at 34 and the response rows at 19. An implementation that sizes every row fails it now | exact |
| XY-16 | row heights with a variance | all four | `vars = q1`, `banner = gen`, `min_eff_n = 0`; `variance = "ci"` under `"cell"`, then `variance = "se"` under `"row"` | under `"cell"` every estimate row is 30. Under `"row"` no estimate row and no variance row stores a height. No row of either block is 31 or 17. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted 31, 19 and 17 | exact |
| XY-17 | row heights in a battery | all four | `vars = c(bat_1, bat_2, bat_3)`, `banner = gen`, `min_eff_n = 0`. Set a variable label of about 100 characters on `bat_1` | no response row stores a height, the first row of item 1 included: the item label in column A is not merged, so Excel fits its row. The title row, the group preface, equals the larger of 21 and `expected_height()` for the preface at the block width, 12 pt, bold. The heading row is 30. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted a computed height on the item's first row and 19 on the others | exact |
| XY-18 | single and SATA sheets freeze column A | all four | the single, SATA and battery call, per-question, with no base note and `variance = NULL` | on the `q1` sheet and on the SATA sheet the pane string holds `xSplit="1"`, `ySplit="5"` and `topLeftCell="B6"` | exact string |
| XY-19 | a battery sheet freezes columns A and B | all four | the same call | on the battery sheet the pane string holds `xSplit="2"`, `ySplit="5"` and `topLeftCell="C6"` | exact string |
| XY-20 | the stacked sheet freezes A, or A and B with a battery | all four | `layout = "stacked"`, `vars = c(q1, q2)`, `banner = gen`, `min_eff_n = 0`; then `vars = c(q1, bat_1, bat_2, bat_3)`; then the second call at `sample_size_display = "bottom"` | the first call's pane holds `xSplit="1"` and `topLeftCell="B6"`. The second call's holds `xSplit="2"` and `topLeftCell="C6"`. The third call's pane string is `""` | exact string |
| XY-21 | each stacked block is styled on its own columns | all four | `layout = "stacked"`, `vars = c(q1, bat_1, bat_2, bat_3)`, `banner = gen`, `min_eff_n = 0` | each block has its own title band, box and column-group edges. The `q1` block's right box border is on its last column; the battery block's is one column further right. The blank row between the blocks has no fill, no border and no stored height | exact string |
| XY-22 | the About sheet | all four | the single, SATA and battery call with all six dataset keys set and `min_eff_n = 50`, so `Female` is withheld and all three blocks are written | each block heading row — `Key` / `Value`, `Subgroups not shown`, `What these numbers mean` — has cells A and B in Calibri 11, bold, colour `FF1F3864`, fill `FFDDE5F0`, left, center, wrap on, with a bottom border `medium` `FF1F3864`. Body cells are Calibri 11, left, top, wrap on; each glossary term in column A is bold. Body rows 2, 4 and so on of each block carry fill `FFEDF1F8` in A and B. A `thin` `FF7F7F7F` outline runs around each block, from its heading row to its last body row. Column A is 44 and column B 90, by the integer part. The sheet holds no merged range and no pane, and no cell holds a left `medium` border | exact string; `floor()` for the widths |
| XY-23 | About rows store no height | all four | the `XY-22` call | no row of the `About` sheet stores a height. The sheet holds no merged range, so Excel fits each row to its wrapped text. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted a computed height on every heading and body row. An implementation that still stores one fails it now | exact |
| XY-24 | the legend and withheld rows follow the text | all four | `vars = q1`, `banner = gen` on the labelled `gen` fixture, `min_eff_n = 50`, `withheld_note = "every"`, `variance = "se"`, and `base_notes = c(q1 = <a note of about 200 characters>)` | the base-note row equals `expected_height()` for the note at the block width, 10 pt, and is more than 18. The legend row is 18. Each withheld line row equals the larger of 18 and `expected_height()` for its line at the block width, 10 pt. The response rows store no height. **New in v0.24.0 (spec v0.29.0, extra 1).** `XY-15` covers the title and the spanner, and no other row covered a withheld line | exact |

**What these rows leave to others.** The widths of the crosstab sheets stay
with `XB-01`, `XB-05` to `XB-07`, `XB-13` and `XB-14`. The house style does not
change them.

#### Happy path — the cover sheet

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| XA-01 | the cover sheet is written and is first | all four | any call | a sheet named `About` exists and is sheet 1 | n/a |
| XA-02 | the cover sheet exists with no dataset metadata | all four | no metadata set | the sheet exists and carries the glossary block. **This is the change from v0.7.0**, which added no sheet in this case | n/a |
| XA-03 | every set key appears, in canonical order | all four | all six keys set | the survey block holds the six display labels in the oracle's canonical key order, each against its value. The labels are those of spec 3.14 (gap 9a): `Survey`, `Dataset`, `Vendor`, `Field start`, `Field end`, `Field period`, for `survey_name`, `data_name`, `vendor`, `field_start`, `field_end` and `field_period`. Assert as an **ordered character vector**, so a transposed pair fails | exact string |
| XA-04 | an unset key produces no row | all four | two keys set, four unset, **on a design with no domain column** | the survey block holds exactly two rows. No blank-valued row exists. The input names the domain condition because the domain row of `XA-13` would be a third row. The first key row is row 2, directly under the `Key` / `Value` row: the survey block has no heading row of its own (spec 3.14, gap 9b) | n/a |
| XA-05 | the glossary writes only the terms that are true of the workbook | all four | `vars = q1`, `banner = group`, `min_eff_n = 50`, `variance = NULL`. **Corrected 2026-11-19:** on `make_all_designs(seed = 42)` this floor withholds level `B` (effective N 47.7) on taylor, replicate and nonprob, and every `group` level on twophase, which also raises `banner_all_withheld`. The test absorbs those warning classes. The glossary text does not depend on what is withheld; the row is about the glossary alone | the glossary block holds **four** of the five terms, each with its text: `Unweighted sample size`, `Effective sample size (ESS)`, `Why a column is missing` and `Percentages`. `Confidence intervals` is **absent**, because `variance` is `NULL`. Assert the four texts and the one absence. The `Percentages` text now opens with a sentence on the percentage base — the people who answered that question, which can be fewer than the sample size above the table — so a run that asserts the four rounding forms alone fails. **Changed in v0.24.0 (spec v0.29.0):** the texts are those of spec 3.15 at v0.29.0. `Why a column is missing` reads `The minimum for this workbook is an effective sample size of 50.` and holds no `listed above` (gap 14). The `Percentages` dash sentence reads `A dash means nobody in that column answered the question, or it was never asked there.` (gap 17). The forms `<0.1%` and `>99.9%` are bare, with no backticks and no quotation marks (gap 21) | exact string |
| XA-05a | the two conditional entries flip with their arguments | all four | the same call at `min_eff_n = 0` and `variance = "ci"` | `Why a column is missing` is **absent**, and `Confidence intervals` is **present** with its text. The two sample-size terms and `Percentages` stay present, and `Percentages` carries the same longer text `XA-05` asserts. This is the row that justifies the `min_eff_n` and `variance` arguments: it differs from `XA-05` in those two alone, and exactly two entries change | exact string |
| XA-05b | the `Why a column is missing` entry states the minimum at every `withheld_note` value | all four | the `XA-05` call — `vars = q1`, `banner = group`, `min_eff_n = 50`, whose withholding warnings the test absorbs (see the `XA-05` correction) — once each at `withheld_note = "once"`, `"every"` and `"none"`. Then one call at `min_eff_n = 12.5` and `"every"` | in all three calls at 50 the entry text holds `The minimum for this workbook is an effective sample size of 50.` At 12.5 it holds `an effective sample size of 12.5.` No cell of the `About` sheet holds `listed above` in any call. Under `"every"` and `"none"` the sheet holds no withheld block, so the number in the entry is the only place the reader finds the minimum. **New in v0.24.0 (spec v0.29.0, gap 14).** The shipped text, "is listed above", fails every call | exact string |
| XA-06 | the withheld block states `None` when nothing was withheld | all four | `min_eff_n = 10`, a floor every subgroup clears on every design | the block exists, names the minimum, and states that nothing was withheld: one row with `Not shown` in column A and `None` in column B (spec 3.14) | n/a |
| XA-07 | the withheld block is absent at `min_eff_n = 0` | all four | `min_eff_n = 0` | no withheld block; the glossary block is still present. `XA-05a` carries the absent-entry assertion for this floor, so this row does not repeat it | n/a |
| XA-13 | the domain row appears only on a restricted design | all four | the domain snippet applied, then the same call without the domain column | with the domain column the survey metadata block holds one more row, below the dataset keys. Its key reads `Restricted to`, and its value names the in-domain row count against the design's total rows. The count equals the oracle's `n` on the restricted design. Without the domain column the row is absent. Assert the presence and the absence, so a row written unconditionally fails | exact string |
| XA-08 | the written file opens on the cover sheet | all four | metadata set; `vars = c(q1, q2)` so data sheets follow | **save the file, then load it back** before asserting: the active sheet of the loaded workbook is 1. Do not read the active sheet from a workbook still in memory — nothing is set there, and the assertion would pass vacuously | n/a |
| XA-09 | a variable named `About` is suffixed | all four | a variable named `About` in `per_question` layout | the workbook holds `About` (the cover sheet) and `About_2` (the data sheet); the cover sheet still holds the glossary, proving the data block did not overwrite it | n/a |
| XA-10 | the collision check folds case | all four | a variable named `about` | the data sheet is suffixed, and the save succeeds. An exact-match implementation aborts here | n/a |
| XA-11 | two variables sharing 31 characters both get sheets | all four | two variables whose first 31 characters match | both sheets exist with distinct names. Pre-existing defect, closed by the same helper | n/a |
| XA-12 | the header row and each block heading are bold | all four | all six keys set; `min_eff_n = 50` on the labelled `gen` fixture, so `Female` is withheld and all three blocks have content | the two header cells `Key` and `Value` resolve to a bold font, and so does each block heading in column A. A value cell in the same block resolves to a non-bold font, which is the contrast the row rests on. Read the resolved font, not the cell text — `XS-02` gives the pattern. Assert every block heading, so a run that bolds the first and no other fails | n/a |

#### Happy path — metadata behavior shared with `export_topline()`

| Id | Scenario | Designs | Input | Expected observable result |
|---|---|---|---|---|
| XM-01 | a universe base note appears with no `base_notes` | all four | `universe` set on `q1` | a base-note row holds the universe text, **verbatim** — no `Base:` prefix is added |
| XM-02 | the caller's base note wins | all four | `base_notes = c(q1 = "Caller text")` with a universe also set | the row reads `Caller text` |
| XM-03 | a battery whose members agree prints the universe | all four | the same text on `bat_1`, `bat_2`, `bat_3` | one base-note row with that text |
| XM-04 | a battery whose members disagree prints none | all four | a different text on `bat_2` | no base-note row |
| XM-05 | a battery with one member unset prints none | all four | universe on `bat_1` and `bat_3` only | no base-note row |
| XM-06 | unanimity is judged on the survivors | all four | differing universe on `bat_2`, which is then dropped for its role; the survivors agree | the block prints the agreed universe |
| XM-07 | a SATA block prints a unanimous universe | all four | the same text on all SATA members | one base-note row |
| XM-08 | a non-substantive `vars` column is dropped | all four | `role = "free_text"` on `q2`; `vars = c(q1, q2)` | a block for `q1`, none for `q2` |
| XM-09 | each of the four non-substantive roles drops | all four | `role` in turn `weight`, `identifier`, `paradata`, `free_text` | the `q2` block is absent in all four runs |
| XM-10 | each of the three substantive roles keeps | all four | `role` in turn `item`, `demographic`, `treatment` | the `q2` block is present and no warning fires |
| XM-11 | a non-substantive `banner` column is dropped | all four | `role = "paradata"` on `reg`; `banner = c(gen, reg)` | no `Region` spanner; the `Gender` spanner is present |
| XM-12 | a battery keeps its type when 2 of 3 survive | all four | `role = "paradata"` on `bat_2` | one battery block holding `bat_1` and `bat_3`, preface intact. **Not** split into two single blocks |
| XM-13 | a battery reduced to one member becomes a single question | all four | `role = "paradata"` on `bat_2` and `bat_3` | `bat_1` renders as a single-response block **without** the preface. Assert the preface is absent |
| XM-14 | a SATA group keeps its type when 2 of 3 survive | all four | `role = "paradata"` on one SATA member | one SATA block with its preface. SATA and battery take different render paths, so this is not covered by `XM-12` |
| XM-15 | the sheet name follows the first survivor | all four | `role = "paradata"` on `bat_1`; `layout = "per_question"` | the sheet is named `bat_2` |
| XM-16 | a design with no `role` set keeps every column | all four | no `var_extra` written | every block present; no warning |
| XM-17 | the classification path raises no deprecation warning | all four | `vars = c(q1, q2)` | no `lifecycle_warning_deprecated` and no tidyselect deprecation warning |

#### Cross-design

Every row above and below runs against every design type in
`.claude/rules/testing.md`, Cross-design testing:

| Design type | Covered |
|---|---|
| `survey_taylor` | yes |
| `survey_replicate` | yes |
| `survey_twophase` | yes |
| `survey_nonprob` | yes — subject to the generator precondition above |

Loop over `names(designs)` and label every assertion with the design name, so a
failure says which design broke. A row that names one design type only is a gap.
Rows marked `taylor` in the tables above are the exception and are marked so
deliberately: each asserts a formatting rule that cannot vary by design, and each
has a companion row that does run across all four.

#### Error paths

| Id | Error class | Trigger | Pattern |
|---|---|---|---|
| XE-01 | `surveyreports_error_vars_all_dropped` | `role = "free_text"` on every column named by `vars` | `expect_error(class = )` and `expect_snapshot(error = TRUE)`. Assert the message names every dropped column and its role |
| XE-02 | `surveyreports_error_vars_all_dropped` is **not** the tidyselect class | the same input | assert the condition does not inherit `surveyreports_error_vars_empty_selection`. A caller filtering on one must not catch the other |
| XE-03 | `surveyreports_error_banner_empty_selection` | `role = "paradata"` on every column named by `banner` | dual pattern |
| XE-04 | `surveyreports_error_duplicate_value_label` | the duplicate-label fixture on a banner column | dual pattern. Assert the message names the column and the repeated label |
| XE-05 | `surveyreports_error_multiple_unlabelled_codes` | the two-unlabelled-codes fixture on a banner column | dual pattern. Assert the message names both codes |
| XE-06 | `surveyreports_error_interaction_not_in_banner` | `interactions` naming a column the role guard drops | dual pattern. This is the **re-validation** path: the same call passes the first check and must fail the second |
| XE-07 | an unused-argument error | `pub_type = "external"`, then `show_n = FALSE`, then `show_eff_n = TRUE` | `expect_error()`. All three arguments are gone, and a call passing any of them must not silently succeed |
| XE-08 | `surveyreports_error_collection_not_supported_for_crosstab` | a `survey_collection` as `design` | `expect_error(class = )` only — the message is snapshotted elsewhere |
| XE-09 | `surveyreports_error_empty_domain` | the domain column `FALSE` for every row | dual pattern |
| XE-10 | `surveyreports_error_not_survey_object` | a plain data frame as `design` | `expect_error(class = )` only |
| XE-11 | `surveyreports_error_invalid_min_eff_n` | five inputs, one per run: `min_eff_n = -5`, then `NA`, then `Inf`, then `c(50, 100)`, then `"100"` | dual pattern. Snapshot the message once; assert the class on all five inputs. Each must abort — none may silently withhold, recycle, compare as a string, or treat `Inf` as a floor that no subgroup clears. `Inf` is the input a guard is most likely to miss, because `Inf >= 0` is `TRUE`. It aborts before any workbook is written, so it never reaches a degenerate render |

| XE-12 | `surveyreports_error_design_variable_selected` | the design's weight column named in `vars` — `vars = c(q1, wt)` | `expect_error(class = )` and `expect_snapshot(error = TRUE)`. Assert the message names the column and the argument `vars`. Assert no file is written. **Runs against every design the generator returns**, because every subclass names a weight column and the twophase design holds it one level down |
| XE-13 | `surveyreports_error_design_variable_selected` | the design's stratum column, then its cluster id column, named in `vars` — one run each | `expect_error(class = )` only; `XE-12` snapshots the `vars` wording. Runs on the taylor design, which is the design that sets both |
| XE-14 | `surveyreports_error_design_variable_selected` on `banner` | the design's weight column named in `banner` | `expect_error(class = )` and `expect_snapshot(error = TRUE)`. **Its own snapshot**, on the rule under **Assertion conventions** for a class whose message names the argument it was raised for: the `banner` wording is different text from the `vars` wording `XE-12` pins. Runs against every design the generator returns |
| XE-15 | `surveyreports_error_design_variable_selected` on a subclass-only slot | one of the replicate design's ten replicate-weight columns named in `vars`; then the twophase design's subset column named in `vars` | `expect_error(class = )` only, one run per design. These are the two cases the broad scope adds: neither column is a weight, a stratum or a cluster id, and a reader that takes `@variables` as a flat list of column names finds neither |
| XE-16 | `surveyreports_error_vars_all_na` | `vars = c(all_na_var, all_na_2)`, `banner = gen` with the labelled `gen` fixture, `min_eff_n = 0` — every selected variable all-NA. Then a second call, the same at the default `min_eff_n`. `gen` carries a variable label, so no missing-label warning is due. `group` carries none, so its banner half would fire at step 14, before the abort — spec 3.11 | First call: `expect_error(class = )` and `expect_snapshot(error = TRUE)`. Assert the message names `all_na_var` and `all_na_2`. Assert no file is written. The snapshot records the error alone, with no `surveyreports_warning_all_na_dropped` before it — spec 3.17. Assert the condition does not inherit `surveyreports_error_vars_all_dropped`. Second call: the `Female` level holds 20 rows and falls below the floor, so an implementation that raises the withholding warnings inside `.build_freq_frame()` raises `surveyreports_warning_subgroup_withheld` before the abort. Wrap `expect_error(class = "surveyreports_error_vars_all_na")` in `expect_no_warning()`, so any warning before the abort fails the row. Assert the class alone, because the first call snapshots it. Assert no file is written — spec 3.11, step 16. **Runs against every design the generator returns** |
| XE-17 | `surveyreports_error_multiple_unlabelled_codes`, an unlabelled code with missing values | `gen` coded 1 (`Male`), 2 (`Female`), 3 with no label, and `NA`, repeating so every design holds both the code and the missing values in scope; `na.rm = FALSE`, `min_eff_n = 0`. Then the same with `reg` and `interactions = list(c("gen", "reg"))`. Then the same data at `na.rm = TRUE` | `expect_error(class = )` on all four designs, for both calls, and no file is written. `expect_snapshot(error = TRUE)` on taylor: this is a new wording for the class, so it takes its own snapshot. Assert the premise first: `get_effective_n(na.rm = FALSE)` returns two missing levels. At `na.rm = TRUE` the call writes the file, and the unlabelled code is its own column with a blank heading and its own unweighted count. **New 2026-11-30 (spec 3.7)** |

**`XE-12` to `XE-15` are the design-variable rows, and they run before the role
guard.** A column may be a design column and also carry `role = "weight"`; the
error still wins. Set no role in these fixtures, so the scenario proves the
design read and not the role table.

**Cross-design coverage of the design-variable rows.** `XE-12` and `XE-14` loop
`names(designs)` and label every assertion with the design name. `XE-13` runs on
taylor alone, because the other subclasses set no stratum and no cluster id, and
`XE-15` runs on replicate and on twophase alone, for the same reason. Together
the four rows reach every slot that holds a column name.
**`survey_nonprob` cannot be exercised yet.** `make_all_designs()` returns
taylor, replicate and twophase only, which is the gap
`.claude/rules/testing.md` records. When the generator gains a nonprob design,
`XE-12` and `XE-14` pick it up with no edit, because both loop the generator's
names.

`XE-04` and `XE-05` must be triggered on a **surviving** banner column. A fixture
that also gives the column a non-substantive role tests the wrong order: the
guard drops it first and no label error fires.

#### Warning paths

Capture the result from the return value:
`expect_warning(result <- export_crosstab(...), class = ...)`. A warning must not
stop the write, so assert the file exists and the return value is the path.

Every class below is user-facing, so the dual pattern of **Assertion
conventions** applies: the class assertion and one snapshot of the message. The
snapshot is taken once per class, on the row marked **dual pattern**. A second
row on the same class asserts the class alone.

| Id | Warning class | Trigger | Expected |
|---|---|---|---|
| XV-01 | `surveyreports_warning_role_dropped` | `role = "free_text"` on `q2` | one warning per argument, naming every dropped column and its role; the file is written. Dual pattern |
| XV-02 | `surveyreports_warning_role_dropped` on `banner` | `role = "paradata"` on one of two banner columns | a separate warning naming `banner`, not `vars`. **Dual pattern, with its own snapshot.** The guard names the argument in the message, so the `banner` wording is different text from the `vars` wording `XV-01` snapshots. Nothing else pins it |
| XV-03 | `surveyreports_warning_subgroup_withheld` | the labelled `gen` fixture at `min_eff_n = 50` | one warning per call, naming each withheld subgroup and its effective N. Fires even at `withheld_note = "none"`. Dual pattern |
| XV-04 | `surveyreports_warning_banner_all_withheld` | `min_eff_n` above every subgroup's effective N | one warning naming each emptied column group; the workbook is still written and holds the Total column alone. **No abort.** Dual pattern — the class is new, so the snapshot is its first |
| XV-05 | `surveyreports_warning_full_sample_below_min` | a design whose own effective N is below `min_eff_n` | one warning; the workbook is written in full, with every column. Dual pattern — the class is new, so the snapshot is its first |
| XV-06 | `surveyreports_warning_missing_variable_label` | `banner = nolab` | one warning naming the banner column. The trigger is **extended** to banner columns by this change, so the message names a banner column for the first time. Dual pattern, on the banner trigger |
| XV-07 | `surveyreports_warning_unknown_role` | `role = "curiosity"` on `q2` | one warning naming the column and the value; the `q2` block is present. Dual pattern |
| XV-08 | `surveyreports_warning_unknown_role` | `role = c("item", "demographic")` on `q2` | one warning; no abort; the block is present |
| XV-09 | `surveyreports_warning_unknown_role` | `role = 3L` on `q2` | one warning; no abort; the block is present |
| XV-10 | `surveyreports_warning_subgroup_suppressed` no longer exists | the withholding call of `XV-03` | assert the raised condition does **not** inherit the old class. The rename must be complete |
| XV-11 | warning order is fixed | a call raising a role drop, a missing label, an all-NA drop and a withholding at once. Add `all_na_var` to `vars` for the all-NA drop | the conditions arrive in the contract's order: role dropped, unknown role, missing label, all-NA dropped, subgroup withheld, banner all withheld, full sample below minimum. Collect the classes in order and compare as a character vector. The three withholding classes are raised in `export_crosstab()` after the `.apply_all_na_drop()` call, so an implementation that raises them inside `.build_freq_frame()` puts them before the all-NA class and fails this row — spec 3.11 |
| XV-12 | none raised | a design with `role` unset everywhere and every subgroup above the floor | neither role warning nor any withholding warning fires |
| XV-13 | none raised | a design whose weights put one group's effective N below 30 | no `surveycore_warning_small_cell` reaches the caller. Use `expect_no_warning()` on that class |
| XV-14 | `surveyreports_warning_all_na_dropped` lists several dropped variables in one warning | `vars = c(q1, all_na_var, q2, all_na_2)`, `banner = group`, `min_eff_n = 0`, the default per-question layout | **one** warning of this class, not two, whose message names `all_na_var` and `all_na_2` in that order and names neither `q1` nor `q2`. Dual pattern — the class is new, so the snapshot is its first. `surveyreports_warning_missing_variable_label` fires too, because `q1` and `q2` carry no label. Its message names `q1` and `q2` and neither dropped variable, because it reads the frequency frame — spec 3.18. The workbook holds the `"About"` sheet and the sheets `q1` and `q2` only; no sheet is named for a dropped variable. The file is written |
| XV-15 | the muffled surveycore warning, with the new warning in its place | `vars = c(all_na_var, q1)`, `banner = group`, `min_eff_n = 0`. Set a variable label on `all_na_var`, `q1` and `group` with `surveycore::set_var_label()`, so no missing-label warning is due | `surveyreports_warning_all_na_dropped` fires once and names `all_na_var`; assert the class alone, because `XV-14` snapshots it. No `surveycore_warning_all_na_freqs` reaches the caller: wrap the `expect_warning()` call in `expect_no_warning(class = "surveycore_warning_all_na_freqs")`. Nothing is withheld, so no other warning is due. The file is written |

#### Edge cases

| Id | Case | Input | Expected behavior |
|---|---|---|---|
| XX-01 | single-row design | a design built from one row; `min_eff_n = 0` | the call succeeds; the unweighted sample size is `1` |
| XX-02 | single-row design at the default floor | the same design, default `min_eff_n` | every subgroup is withheld; `banner_all_withheld` and `full_sample_below_min` both fire; the file is written |
| XX-03 | all-NA variable | `vars = c(q1, all_na_var)`, `min_eff_n = 0`; `banner = group` for `export_crosstab()`. All four designs | the call succeeds and returns the path, in both functions. `surveyreports_warning_all_na_dropped` fires once and names `all_na_var`; assert the class alone, because `XV-14` snapshots it. The variable is dropped: in `export_crosstab()` the workbook holds the `"About"` sheet and the `q1` sheet only, and in `export_topline()` no cell of the `"Topline"` sheet holds `all_na_var`. The `q1` block is unchanged against the same call with `vars = q1`, cell by cell, so its sample-size rows report the design's in-scope rows |
| XX-04 | single-value variable | `d@data$constant <- "Agree"` | one response row; the sample-size rows are unchanged against another variable on the same design |
| XX-06 | unused factor level on the banner | a factor banner with a level held by no row | no column for that level, and no withheld-list entry for it — surveycore drops it before the floor applies |
| XX-07 | unobserved value label on the banner | `Other = 3` with no row holding code 3 | no column, no withheld entry, no mention anywhere |
| XX-08 | exactly one unlabelled observed code | the partly labelled `gen` fixture | the unlabelled code is a real subgroup with its true unweighted count; at `min_eff_n = 50` it is withheld and the list names it as a missing label rather than as code `3` |
| XX-09 | self-banner | a variable named in both `vars` and `banner` | that banner column is skipped for that variable; unchanged |
| XX-10 | empty domain with a role-dropped column | the domain `FALSE` everywhere **and** `role = "free_text"` on one `vars` column | `surveyreports_error_empty_domain` fires. **No role warning is raised first.** The domain check always wins |
| XX-11 | `stacked` layout | `layout = "stacked"`, `vars = c(q1, q2)` | one `Crosstab` sheet plus the cover sheet; the two blocks are separated by one blank row; the second block's sample-size rows sit under its own heading row |
| XX-12 | a variable with missing values | 60 of 200 rows missing on `q1` | the response rows total less than the sample size above them, and the call raises no warning about it. The stated contract |
| XX-13 | zero data columns | `show_total = FALSE` with `min_eff_n` above every subgroup's effective N | the block holds **no data column**. Assert three things. First, no cell to the right of the label column holds a value, on every written row. Second, column A holds, in order: the question text, a blank cell for the spanner row, `Response`, `Unweighted sample size`, `Effective sample size`, then one response label per value of `q1` — the default `sample_size_display = "top"`, with no base note and no variance legend, so rows 2 and 3 of the block are absent. Third, the file opens and the return value is the path. Two warnings fire, and both are true: `banner_all_withheld`, and `subgroup_withheld` because subgroups fell below the floor. Assert both classes. Assert that no third warning arrives, since no class describes the empty block itself |
| XX-14 | a group with one all-NA item keeps the group | the all-NA `sata_a` and `bat_1` snippets; `vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3)`, `min_eff_n = 0`; `banner = group` for `export_crosstab()`. Then a second call with `bat_2` all-NA as well. All four designs | `surveyreports_warning_all_na_dropped` fires once and names `sata_a` and `bat_1`, in that order; class alone. In `export_crosstab()` the SATA block holds the items `sata_b` and `sata_c`, on a sheet named `sata_b`, and the battery block holds `bat_2` and `bat_3`, on a sheet named `bat_2`. Each block keeps its group preface as its title. No cell of either sheet names `sata_a` or `bat_1`. In `export_topline()` the SATA and battery blocks hold the same surviving items, and no cell holds `sata_a` or `bat_1`. In the second call the warning names `bat_1` and `bat_2`, and the battery block holds `bat_3` alone, still under the group preface, on a sheet named `bat_3` — spec 3.19 and spec VI |
| XX-15 | a group whose every item is all-NA is dropped | `bat_1`, `bat_2` and `bat_3` all set to `NA_integer_`; `vars = c(q1, bat_1, bat_2, bat_3)`, `min_eff_n = 0`; `banner = group` for `export_crosstab()`. All four designs | the call succeeds. `surveyreports_warning_all_na_dropped` fires once and names `bat_1`, `bat_2` and `bat_3`; class alone. In `export_crosstab()` the workbook holds the `"About"` sheet and the `q1` sheet only. In `export_topline()` no cell holds the battery preface or any `bat_*` name. No error fires, because `q1` survives |
| XX-16 | a variable all-NA inside the domain only | the domain snippet and the `dom_na` snippet; `vars = c(q1, dom_na)`, `min_eff_n = 0`; `banner = gen` for `export_crosstab()`, with the labelled `gen` fixture. Then the same call without the domain column. All four designs | on the restricted design `dom_na` is dropped: `surveyreports_warning_all_na_dropped` fires once and names it, and no block or sheet is written for it. Without the domain column `dom_na` holds values outside group `A`, so it keeps its block and no all-NA warning fires. Run both calls, so an implementation that reads the column across every row fails the first half |
| XX-17 | an all-NA variable under `na.rm = FALSE` is dropped | the all-NA `sata_a` snippet; `vars = c(q1, all_na_var, sata_a, sata_b, sata_c)`, `banner = group`, `na.rm = FALSE`, `min_eff_n = 0`. Then a second call with `vars = c(all_na_var, all_na_2)` and the same arguments. All four designs. `export_crosstab()` only | first call: the call returns the path, and no error reaches the caller. Measured 2026-11-05 on surveycore 1.2.0: without the catch of spec 2.3, `get_freqs()` aborts here with `surveycore_error_all_na`. `surveyreports_warning_all_na_dropped` fires once and names `all_na_var` and `sata_a`, in that order; assert the class alone, because `XV-14` snapshots it. The workbook holds the `"About"` sheet and the sheets `q1` and `sata_b` only. The SATA block holds the items `sata_b` and `sata_c` under its group preface, and no cell names `all_na_var` or `sata_a`. `surveyreports_warning_missing_variable_label` can fire too, for the unlabelled fixture columns. It is not under test here, and it names neither dropped variable, because it reads the frequency frame — spec 3.18. Second call: `expect_error(class = "surveyreports_error_vars_all_na")`, class alone, because `XE-16` snapshots it. Assert the condition does not inherit `surveycore_error_all_na`, and assert no file is written — spec 3.13, spec 3.18 and spec 3.19 |

**Six of these rows run against both functions.** `XX-01` (a single-row
design), `XX-03` (an all-NA variable), `XX-04` (a single-value variable),
`XX-14` (an all-NA group item), `XX-15` (an all-NA group) and `XX-16` (all-NA
inside the domain) turn on the design and the variable, not on a banner, so
each one runs against `export_topline()` as well as `export_crosstab()`. Loop
the two functions, or write the block twice, and label each assertion with the
function name.

The rest belong to `export_crosstab()` alone: `XX-02`, `XX-06`, `XX-07`,
`XX-08`, `XX-09`, `XX-11` and `XX-13` are banner, withholding or layout cases,
and `XX-12` reads the sample-size rows, which `export_topline()` does not
write. `XX-13` turns on `show_total` and `XX-17` turns on `na.rm`, and
`export_topline()` takes neither argument.
`XX-10`'s topline companion is `TE-03`.

**Zero-weight rows have no scenario, and cannot have one.** A zero-weight row
cannot reach either export function. surveycore's constructor rejects a
non-positive weight and aborts with class
`surveycore_error_weights_nonpositive`. Measured on surveycore `1.1.0.9000`:
one weight of `0` in 20 rows aborts with "Weight column w has 1 non-positive
value(s). All non-NA weights must be strictly greater than 0." The case is
covered upstream, so no scenario here can build the fixture. The id `XX-05` is
retired and left vacant; no later row takes the number.


#### Result structure

Assert all of this before any numerical check, in every block:

- `withVisible(export_crosstab(...))` gives `visible = FALSE`, and `value`
  identical to the `file_name` argument.
- `file.exists(file_name)` is `TRUE` and the file size is above `0`.
- The workbook loads, and its first sheet is named `About`.
- In `per_question` layout, one sheet exists per surviving question group.
- In `stacked` layout, exactly two sheets exist: `About` and `Crosstab`.
- Every estimate cell is character.
- Every sample-size cell is numeric, and no sample-size cell holds a `%`.
- Cell values are compared with `expect_identical()` when they are text and
  `expect_equal()` when they are numeric.

#### Numerical accuracy

Tag every description `[numerical]`. Compare against the oracle, never against a
re-derivation of the Kish formula, and never against the package's own
formatter.

| Id | Estimand | Designs | Comparison | Tolerance |
|---|---|---|---|---|
| XN-01 | the full-sample unweighted count | all four | equals `get_effective_n(d)$n`, compared as integers | exact |
| XN-02 | the full-sample effective N | all four | equals `round(get_effective_n(d)$n_eff, 1)`. The cell is written at one decimal, so the oracle is rounded to one decimal before the comparison | 1e-8 against the rounded value |
| XN-03 | a subgroup's two counts | all four | the unweighted cell equals `get_effective_n(d, group = <banner>)$n` for the matching level, exactly. The effective cell equals `round(n_eff, 1)` for that same level | exact for n; 1e-8 against the rounded n_eff |
| XN-04 | the counts against the design's in-scope rows | all four | the unweighted count equals the number of rows the design tabulates. For the twophase design that is the phase-2 subset — 119 rows at `seed = 42` — not `nrow(d@data)`. Compute the expected count from the design in the test rather than hard-coding it for the other types | exact |
| XN-05 | the counts on a domain-restricted design | all four | the unweighted count equals the in-domain row count. Do **not** compare against the tabulated variable's N | exact |
| XN-06 | a Total-column estimate | all four | the cell equals `paste0(round(pct * 100, 1), "%")` over `get_freqs(d, q1)` for the matching level | exact string |
| XN-07 | a banner-column estimate | all four | the cell equals the same construction over `get_freqs(d, q1, group = <banner>)` for the matching level and column | exact string |
| XN-08 | an interaction-cell estimate | all four | the same, over the crossed grouping | exact string |
| XN-09 | the standard error in a cell | all four | the parenthesised value equals `paste0("(", round(se * 100, 1), "%)")` over the oracle's `se`. The `%` is required: one `%` per number | exact string |
| XN-10 | the interval bounds in a cell | all four | the parenthesised value equals `paste0("(", round(ci_low * 100, 1), "% \u2013 ", round(ci_high * 100, 1), "%)")` over the oracle: one `%` per bound, and the separator is an en-dash (U+2013) with one space on each side | exact string |

`XN-04` is the row that guards the twophase defect: an effective N above the raw
N of the table it labels. `XN-05` is the same guard for a domain-restricted
design.

---

### `export_topline`

`export_topline()` receives the metadata change and **no presentation change**.
Every row below asserts that boundary as much as it asserts the behavior.
**One exception, from `feature/house-style`:** the house style of spec 3.21
changes the look of the topline sheet, and no cell value. The `TY-` rows hold
it. Spec v0.29.0 settles gap 22: the topline style lands in that PR, so the
`TY-` rows are firm. The scope-boundary rows `TP-09` to `TP-12` still hold.

#### Happy path

| Id | Scenario | Designs | Input | Expected observable result |
|---|---|---|---|---|
| TP-01 | a universe base note appears | all four | `universe` on `q1`, `base_notes = NULL` | a base-note row holds the universe text verbatim |
| TP-02 | the caller's note wins | all four | both sources set | the row reads the caller's text |
| TP-03 | a battery whose members agree prints the universe | all four | the same text on all three | one base-note row |
| TP-04 | a battery whose members disagree prints none | all four | a differing text on `bat_2` | no base-note row |
| TP-05 | a non-substantive `vars` column is dropped | all four | `role = "free_text"` on `q2` | a block for `q1`, none for `q2` |
| TP-06 | the cover sheet appears, with a topline glossary | all four | any call at `variance = NULL` | a sheet named `About` exists and is sheet 1, carrying the glossary. The glossary holds `Unweighted sample size` and `Effective sample size (ESS)`, and holds **neither** `Why a column is missing` **nor** `Percentages`. Assert both absences: a topline workbook withholds nothing and its cells are numbers, so both entries would be false |
| TP-06a | a topline glossary carries no interval entry, even under `variance = "ci"` | all four | the same call at `variance = "ci"` | `Confidence intervals` is **absent**. The two absences of `TP-06` still hold. A topline workbook carries the two sample-size entries and no other, at every `variance` value: no topline cell shows an interval. **Changed in v0.24.0 (spec v0.29.0, gap 19):** this row asserted the entry present. The shipped call passes `variance` to the cover sheet, so it writes the entry and fails this row |
| TP-07 | the cover sheet carries no withheld block | all four | any call | no withheld block. `export_topline()` withholds nothing |
| TP-08 | the classification path raises no deprecation warning | all four | `vars = c(q1, q2)` | no tidyselect deprecation warning |
| TP-09 | **the percentage cells stay numeric** | all four | `vars = q1` | every estimate cell is numeric. This asserts the scope line: Part B did not leak |
| TP-10 | **the `N` column is still written** | all four | `show_n = TRUE` | a heading cell reads `N`. The topline layout is unchanged |
| TP-11 | **the effective N stays in the header** | all four | `show_eff_n = TRUE` | the percentage column's header holds the effective N as header text; no sample-size row exists. `TN-01` fixes the header's exact form |
| TP-12 | no subgroup is ever withheld | all four | a design with a tiny subgroup | no withholding warning of any class fires |
| TP-13 | a SATA block renders in its own shape | all four | `vars` naming the three SATA members; `base_notes = NULL` | one SATA block, with its preface and one data row per item. The block is **not** three single-response blocks, and its label column is not the battery pair of `Item` and `Response`. `TP-03` and `TP-04` run a battery group and assert its base note, not its shape, so the SATA route has no other row |

`TP-09` to `TP-12` are the scope-boundary rows. They fail if the crosstab
rebuild reaches shared render code it should not. The topline house style of
`feature/house-style` does not change them: a percentage cell stays a number,
and the `N` column and the effective-N header stay. The `TY-` rows assert the
look, and these rows assert the content.

#### House style

**These rows are firm.** Spec v0.29.0 settles gap 22: the house style reaches
`export_topline()` in `feature/house-style` — spec 3.21.4. They are tested in
that PR.

The readers, the `expected_height()` helper and the ARGB rule of the crosstab
house-style rows apply here too. Every row runs on all four designs, except
`TY-09` and `TY-10`, which run on the two-wave collection of the next section.

| Id | Scenario | Designs | Input | Expected observable result | Tolerance |
|---|---|---|---|---|---|
| TY-01 | the base font, the gridlines and no pane | all four | `vars = c(q1, sata_a, sata_b, sata_c, bat_1, bat_2, bat_3)` | the workbook's first font entry is Calibri, size 11, colour `FF000000`, with no `scheme` element. The `About` and `"Topline"` sheet views hold `showGridLines="0"`. The `"Topline"` pane string is `""` | exact string |
| TY-02 | the single-response block | all four | `vars = q1`, `show_n = TRUE`, `base_notes = c(q1 = "Base: all adults")` | `A1` is Calibri 12, bold, colour `FFFFFFFF`, fill `FF1F3864`, left, center, indent 1, wrap on, merged across `A1:C1`. Row 2 is merged across the block, Calibri 10, italic, colour `FF404040`. The heading row is Calibri 11, bold, colour `FF1F3864`, fill `FFDDE5F0`, wrap on, with a bottom border `medium` `FF1F3864`; `Response` is left, and `%` and `N` are center. A response label is Calibri 11, left, center, wrap on. A percentage cell holds a number, right, center, with the General format. An `N` cell holds a number, right, center, format `#,##0`. The `Total` row is bold, colour `FF000000`, with a top border `thin` `FF1F3864` on every cell; its `100%` and its `N` are right, center | exact string |
| TY-03 | the zebra stripe | all four | the `TY-02` call | body rows 2, 4 and so on, counted from the row under the heading row, carry fill `FFEDF1F8` in `A` to `C`. Rows 1, 3 and so on, and the `Total` row, carry none | exact string |
| TY-04 | the block box and the column-group edge | all four | the `TY-02` call | a `thin` `FF7F7F7F` outline runs from the title row to the `Total` row. Column B has a left border `medium` `FF1F3864` on every row from the heading row to the `Total` row. No other column holds a left `medium` border | exact string |
| TY-05 | the SATA block | all four | `vars = c(sata_a, sata_b, sata_c)` | the block has no `Total` row. The item rows take the stripe by row. The box ends at the last item row, and the column B edge runs from the heading row to that row | exact string |
| TY-06 | the battery block | all four | `vars = c(bat_1, bat_2, bat_3)`, with the same universe on all three, so the preface has a base note | the preface row is the navy band, and neither it nor its base note holds a border. Each item heading row is Calibri 11, bold, colour `FF1F3864`, no fill, left, center, wrap on, merged across the block. Each item table is boxed from its item heading row to its `Total` row | exact string |
| TY-07 | the topline widths | all four | `vars = q1`, `show_n = TRUE`, then `show_n = FALSE` | column A is 44 and every data column 10, by the integer part | `floor()` of the stored width |
| TY-08 | the title row follows the text, and no other row does | all four | `vars = q1`, `show_eff_n = TRUE`, `base_notes = c(q1 = "Base: all adults")`, with a variable label of about 150 characters on `q1` | the title row equals `expected_height()` for the label at width 64, 12 pt, bold, and is more than 21. The base-note row is 18. The heading row, every body row and the `Total` row store no height: none is merged, so Excel fits each one, the three-line `%\n(Eff N=…)` header included. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted a height on every row, with the heading row at 49 and the body rows at 19 | exact |
| TY-09 | the collection path | collection | the two-wave collection of `TC-01`, `vars = q1` | the `Total` and wave heading cells are center, with the heading style of `TY-02`. The heading row stores no height. Column A is 44 and every data column 10. Column B alone holds the left `medium` `FF1F3864` edge. **Changed in v0.24.0 (spec v0.29.0, extra 1):** this row asserted a heading row of 34 | exact string; `floor()` for the widths |
| TY-10 | the About sheet of a collection | collection | the collection of `TC-05`, with four or more keys in each wave | the `Key` / `Value` row and each wave-name row take the block heading style of `XY-22`. Each wave block is boxed from its wave-name row to its last key row. Column A is 44 and column B 90 | exact string; `floor()` for the widths |
| TY-11 | a battery item heading follows the text | all four | `vars = c(bat_1, bat_2, bat_3)`, `show_n = TRUE`, with a variable label of about 100 characters on `bat_1` | the item heading row of `bat_1` equals the larger of 19 and `expected_height()` for that label at width 64, 11 pt, bold, and is more than 19. The item heading rows of `bat_2` and `bat_3` follow the same formula over their own labels. The heading, body and `Total` rows of each item table store no height. **New in v0.24.0 (spec v0.29.0, gap 22 and extra 1)**: the item heading is merged across the block, so it is a computed row | exact |

#### Collection path — `export_topline()` only

Build a two-wave collection from designs made by `make_all_designs(seed = 42)`
and `make_all_designs(seed = 7)`.

| Id | Scenario | Input | Expected observable result |
|---|---|---|---|
| TC-01 | a collection with universe metadata does not abort | `universe` on `q1` in both waves | the call returns the path; the file exists; a base-note row appears |
| TC-02 | differing universes across waves print none | a different text in wave 2 | the call succeeds; no base-note row for `q1` |
| TC-03 | the role guard on a collection does not abort | `role = "item"` on `q1` in both waves | the call returns the path; both blocks present |
| TC-04 | a role differing between waves keeps the column | `role = "paradata"` in wave 1 only | the `q2` block is present |
| TC-05 | dataset metadata writes one block per wave | four or more keys set in each wave | the `About` sheet holds a header row, then one block per wave in `@surveys` order: the wave name alone in column A, then that wave's set keys, then one blank row; none after the last. Assert each wave's labels as an **ordered character vector** |
| TC-06 | a wave with no keys still gets a heading | metadata in wave 1 only | the wave 2 heading is present, bold, with no rows under it |
| TC-07 | a collection with no metadata still gets the sheet | no metadata written | the `About` sheet exists and carries the glossary. **Changed from v0.3.0**, where no sheet was written |
| TC-08 | `show_eff_n` on a collection does not abort | `show_eff_n = TRUE` | the call returns the path and the file exists. The per-wave effective N is computed on a different join from the single-design one, so a missing branch aborts here and nowhere else. No workbook cell reports that value, which is what `TN-03` asserts, so this row asserts the call and not a cell |
| TC-09 | a variable all-NA in one wave only keeps its block | the `coll_na_first` and `coll_na_second` snippets, one call each; `vars = c(q1, q3)` | both calls return the path, and no `surveyreports_warning_all_na_dropped` fires. The `q3` block is present in both, and its block title is `q3`. Its heading row holds `Total` and one wave heading, for the wave with values only. A wave heading is the wave name, then `\n(n=`, the count and `)` (`R/export-topline.R:303-308`). Measured 2026-11-05 with the fix of spec 2.3: the cells read `Total` and `w2\n(n=200)` for `coll_na_first`, and `Total` and `w1\n(n=200)` for `coll_na_second`. Take the text of each heading cell before the first `\n`, and compare it as an ordered character vector, with `expect_identical()`, to `c("Total", "w2")` for `coll_na_first` and `c("Total", "w1")` for `coll_na_second`. The row tests which waves have a column, not the count, so a third heading or a missing one fails it. The all-NA wave writes no column in the block, as today — spec 3.19. `coll_na_first` is the half that fails today: measured 2026-11-05, it aborts with "subscript out of bounds" at `R/export-utils.R:344`, because the pooled `Total` reads its question text from wave 1 — spec 2.3 |
| TC-10 | a variable all-NA in every wave is dropped | the two-wave collection of this section; `vars = c(q1, q2, all_na_var)`. `all_na_var` is all-NA in both waves | the call returns the path. Today it aborts with "subscript out of bounds" at `R/export-utils.R:344` — measured 2026-11-05. `surveyreports_warning_all_na_dropped` fires once and names `all_na_var`; class alone. The `q1` and `q2` blocks are present, and no cell of the `"Topline"` sheet holds `all_na_var` |

**TC-01, TC-03 and TC-05 are the three highest-value rows in this document.
Write them first.** Each gates a metadata read that aborts on a collection. A
call that reaches one without a branch aborts, so these three turn a silent
regression in every trend workbook into a test failure.

#### Error and warning paths

| Id | Class | Trigger | Pattern |
|---|---|---|---|
| TE-01 | `surveyreports_error_vars_all_dropped` | every `vars` column non-substantive | dual pattern |
| TE-02 | `surveyreports_error_not_survey_object` | a plain data frame | `expect_error(class = )` only |
| TE-03 | `surveyreports_error_empty_domain` | the domain `FALSE` for every row **and** `role = "free_text"` on one `vars` column | dual pattern. **No role warning is raised first** — the domain check always wins. The topline companion to `XX-10` |
| TE-04 | `surveyreports_error_design_variable_selected` | the design's weight column named in `vars` — `vars = c(q1, wt)` | `expect_error(class = )` only; `XE-12` snapshots this class for the `vars` wording, and both functions raise the same text for the same argument. Assert no file is written. Runs against every design the generator returns. This row is the one that proves the error reaches `export_topline()`: the function takes `vars`, so the check applies to it |
| TE-05 | `surveyreports_error_vars_all_na` | `vars = c(all_na_var, all_na_2)` — every selected variable all-NA | `expect_error(class = )` only; `XE-16` snapshots this class, and both functions raise the same text for the same `vars`. Assert no file is written. Today the call writes a `"Topline"` sheet with no data — spec V. Runs against every design the generator returns |
| TW-01 | `surveyreports_warning_role_dropped` | `role = "free_text"` on `q2` | `expect_warning(class = )` only; the file is still written. `XV-01` snapshots this class. Both functions run the same guard on `vars`, so the two messages are the same text and a second snapshot adds a file without adding coverage |
| TW-02 | `surveyreports_warning_unknown_role` | `role = "curiosity"` on `q2` | `expect_warning(class = )` only; the block is present. `XV-07` snapshots this class, for the reason `TW-01` gives |
| TW-03 | `surveyreports_warning_all_na_dropped` lists several dropped variables in one warning | `vars = c(q1, all_na_var, q2, all_na_2)` | `expect_warning(class = )` only; `XV-14` snapshots this class, and both functions raise the same text for the same `vars`. One warning of this class. Keep the returned condition, and assert that its message names `all_na_var` and `all_na_2` and neither `q1` nor `q2`. The `surveyreports_warning_missing_variable_label` that `q1` and `q2` raise names neither dropped variable, because it reads the frequency frame — spec 3.18. The call returns the path, and the `q1` and `q2` blocks are present. Runs against every design the generator returns. The topline counterpart of `XV-14` |
| TW-04 | the muffled surveycore warning, with the new warning in its place | `vars = c(all_na_var, q1)`, with a variable label on `all_na_var` and `q1` set by `surveycore::set_var_label()` | `surveyreports_warning_all_na_dropped` fires once and names `all_na_var`; class alone. No `surveycore_warning_all_na_freqs` reaches the caller: wrap the call as `XV-15` does. The file is written. Runs against every design the generator returns. The topline counterpart of `XV-15` |

#### Numerical accuracy

| Id | Estimand | Designs | Comparison | Tolerance |
|---|---|---|---|---|
| TN-01 | the reported effective N | all four | the effective N sits inside the **percentage column's header cell** as text, not in a cell of its own. The header reads `%`, a line break, then `(Eff N=`, the number, then `)`. The number is a **whole number** with a thousands separator. Build the expected header string in the test from `round(get_effective_n(d)$n_eff)` and compare the header text exactly. A one-decimal oracle fails this row. A single design writes **no Total column**, so no header cell reads `Total`: that word appears only as the label of the final `100%` row. A row written against a `Total` header asserts a cell this route does not write | exact string |
| TN-02 | the reported N against in-scope rows | all four | equals the rows the design tabulates — the phase-2 subset for twophase, the in-domain rows for a domain-restricted design | exact |
| TN-03 | the per-wave header count | collection | **no header on a collection carries an effective N.** Each wave's header reads the wave name, a line break, `(n=`, a count, then `)`. The count is that wave's unweighted response count for the tabulated variable, so build it from `sum(get_freqs(<that member>, q1)$n)` and compare the header text exactly, wave by wave. It is a whole number with a thousands separator, and it is written whether or not `show_eff_n` is set. The `Total` column's header reads `Total` alone, because the pooled Total has no effective N to write. This row was written against the `Eff N` form and is corrected here against the measurement. The code path that would have written an effective N into the `Total` header is removed by this work, so the row asserts shipped behavior and not an unreachable path | exact string |
| TN-04 | frequencies are unchanged | all four | the rendered percentages equal `round(pct * 100, decimals)` over `get_freqs(d, q1)` for the matching level, compared **as numbers**. Two corrections to the obvious oracle: the cell holds percentage points, not a proportion, and the cell is already rounded to `decimals`. Run the row at the default `decimals = 1L`, so both sides are rounded to one decimal and the tolerance keeps its meaning | 1e-10 against the rounded value |

`TN-04` is the topline companion to `XN-06` and it compares numbers, not
strings. That difference is the scope line, asserted.

---

## Tolerances

| Estimand | Tolerance |
|---|---|
| Point estimates (proportion, mean, total) | `1e-10` |
| SE / variance | `1e-8` |
| CI bounds | `1e-6` |
| Effective N | `1e-8` — an SE-class quantity, not a point estimate |
| Unweighted counts | exact — integers |
| Rendered cell text | exact string |

**Deviations:** none. Effective N is listed under the SE tolerance rather than
the point-estimate tolerance because it is a variance-derived quantity; that is
a classification, not a loosening.

Rendered text is compared exactly because a string comparison has no tolerance
to relax. Where a rounded cell could sit on a boundary, the fixture is chosen so
it does not — a fixture that lands exactly on `0.05` at one decimal is a fixture
bug, not a tolerance question.

**A rounded cell is compared against a rounded oracle.** Where a workbook cell
is written at a fixed precision, the scenario rounds the oracle to that same
precision first, and the tolerance above then applies to the rounded pair.
`XS-03`, `XS-04`, `XN-02`, `XN-03` and `TN-04` do this; `TN-01` and `TN-03`
round to a whole number and compare the header text exactly. `TN-01` rounds an
effective N; `TN-03` sums integer counts, so its oracle needs no rounding. A tolerance is
never widened to absorb the rounding. The effective sample size measures
`184.979064` on the taylor design at `seed = 42` and the one-decimal cell holds
`185.0`, a gap of `0.0209`. That gap is seven orders above the `1e-8`
tolerance, so an unrounded oracle fails the row on correct code.

---

## Assertion conventions

- Structural (names, character vectors, column presence, `NULL`/`NA`):
  `expect_identical()`
- Numeric (proportions, estimates, SEs, effective N): `expect_equal()` with the
  tolerance above
- Rendered cell text: `expect_identical()`
- Errors: the dual pattern — `expect_error(class = )` **and**
  `expect_snapshot(error = TRUE)`
- Warnings: the dual pattern — `expect_warning(result <- ..., class = ...)`
  **and** `expect_snapshot()` of the message. Then assert the file exists and
  the return value is the path
- No `withCallingHandlers()` and no `tryCatch()` in tests

`.claude/rules/testing.md` owns the dual pattern and the one-snapshot-per-class
rule for both condition types. This document names the scenarios the rule
applies to.

**The argument-wording exception, applied here.** A class whose message names
the argument it was raised for takes one snapshot per wording. `XV-01` and
`XV-02` are the pair — the same class, raised for `vars` and for `banner`, two
texts, two snapshots. `TW-01` is the other side of the same test: both
functions raise that class for `vars`, the text is the same, and the second
scenario asserts the class alone and says where the snapshot lives.

**Snapshot handling for this change.** Every committed crosstab snapshot moves.
That is expected, not a failure. `testing.md` owns the review procedure and
loads into every session, so this document does not restate it.

---

## Profile gates

The tester runs all of these unless a skip condition applies.

- [ ] `devtools::document()` — `NAMESPACE` and `man/` unchanged after the run
- [ ] `devtools::test()` — all tests pass
- [ ] `devtools::run_examples()` — all `@examples` run clean
- [ ] `R CMD build`
- [ ] `R CMD check --as-cran` — 0 errors, 0 warnings, notes reviewed
- [ ] `pkgdown::build_site()` — site builds
- [ ] `covr::package_coverage()` — 95% floor, 98% target, no uncovered new lines
- [ ] `air format --check .` — every R file already formatted
- [ ] The warning count from `devtools::test()` has dropped from 88 to 8 or
      fewer. The deprecation fix removes 80 of them, and a count that has not
      moved means the fix did not land at both call sites
- [ ] `make_all_designs()` returns four designs. Assert the count, not the loop
