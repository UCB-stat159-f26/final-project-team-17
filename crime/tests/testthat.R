# Run from crime/: Rscript --vanilla tests/testthat.R
if (!file.exists("shared/crime_processing.R")) {
  stop("Run this test entry point from the crime/ directory.", call. = FALSE)
}
source("shared/crime_processing.R")
results <- testthat::test_dir("tests/testthat", reporter = "summary", stop_on_failure = TRUE)
summary <- as.data.frame(results)
cat(sprintf("%d test groups; %d passed assertions.\n", nrow(summary), sum(summary$passed)))
