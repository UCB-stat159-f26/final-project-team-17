# Execute from crime/: Rscript --vanilla scripts/run_analysis.R
# Used by make analysis. Quarto notebooks execute these same scripts in order.
if (!file.exists("data/source_manifest.json")) {
  stop("Run from the crime directory, or use make -C crime analysis.")
}
source("scripts/01_clean.R", local = TRUE)
source("RQ1_time/crime_rq1.R", local = TRUE)
source("RQ2_space/crime_rq2.R", local = TRUE)
source("scripts/04_report_values.R", local = TRUE)
writeLines(capture.output(sessionInfo()), "tables/session_info.txt")
cat("Crime analysis completed. Tables and figures regenerated.\n")
