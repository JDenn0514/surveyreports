# export_crosstab() aborts when an unlabelled banner code meets missing values under na.rm = FALSE (XE-17)

    Code
      export_crosstab(d, vars = q1, banner = gen, file_name = out, min_eff_n = 0,
        na.rm = FALSE)
    Condition
      Error in `export_crosstab()`:
      x Banner column gen has an observed code with no value label and missing values.
      i Under `na.rm = FALSE` the unlabelled code 3 and the missing values would share one column.
      v Use `surveycore::set_val_labels()` to label the code, or use `na.rm = TRUE`.

