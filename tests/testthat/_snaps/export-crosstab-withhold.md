# export_crosstab() rejects an invalid min_eff_n before writing (XE-11)

    Code
      export_crosstab(d, vars = q1, banner = gen, file_name = out, min_eff_n = -5)
    Condition
      Error in `export_crosstab()`:
      x `min_eff_n` must be a single finite number at or above 0.
      i Got -5.
      v Use a single number at or above 0, such as the default 100.

