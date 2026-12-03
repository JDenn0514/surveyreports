# openxlsx2 zips each workbook it saves. On Windows it starts the Rtools
# zip.exe for each save, by default. The suite saves thousands of workbooks,
# and with parallel testthat many test processes start zip.exe at the same
# time. These two options make openxlsx2 zip with the zip package inside the
# R process instead. The saved workbook holds the same parts, so no assertion
# changes. The options go back to their old values when the tests end.
#
# The zip package is in Suggests. Without it, openxlsx2 cannot fall back to
# anything once these options are set, so they are set only when zip is
# installed.
if (requireNamespace("zip", quietly = TRUE)) {
  withr::local_options(
    openxlsx2.no_utils_zip = TRUE,
    openxlsx2.no_bsdtar = TRUE,
    .local_envir = testthat::teardown_env()
  )
}
