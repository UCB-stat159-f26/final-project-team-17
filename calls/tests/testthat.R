# Run all tests from the calls/ folder:  Rscript tests/testthat.R
library(testthat)

source("R/calls.R")
source("R/download.R")
source("R/plotting.R")

test_dir("tests/testthat", stop_on_failure = TRUE)
