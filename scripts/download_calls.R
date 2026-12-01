# Download a fresh snapshot of the BPD Calls for Service table.
#
# Run from the repository root:
#
#     Rscript scripts/download_calls.R
#
# The snapshot used in the report is already stored in data/raw. You only
# need this script if you want newer data. Results will then change slightly.

source("R/download.R")

# Allow slow answers from the server (the default is 60 seconds).
options(timeout = 300)

out <- "data/raw/calls_for_service_raw.csv.gz"

calls <- fetch_feature_layer(CALLS_URL)

# Write the timestamp as plain digits, not as 1.79e+12.
calls$CreateDatetime <- ifelse(
  is.na(calls$CreateDatetime), NA_character_, sprintf("%.0f", calls$CreateDatetime)
)

dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
readr::write_csv(calls, out, na = "")
cat("Saved", format(nrow(calls), big.mark = ","), "rows to", out, "\n")
