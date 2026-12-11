# Clean the fixed snapshot, verify analysis units, and export a reproducible audit.
# Run from crime/: Rscript scripts/01_clean.R
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
})
source("shared/crime_processing.R")
source("shared/crime_plotting.R")

raw_path <- "data/raw/berkeley_cases_2026-12-09.csv.gz"
mapping_path <- "data/category_mapping.csv"
if (!file.exists(raw_path) || !file.exists(mapping_path)) {
  stop("The fixed raw snapshot and category_mapping.csv must be present.")
}
raw <- read_csv(raw_path, col_types = cols(.default = col_character()),
                name_repair = "unique_quiet", show_col_types = FALSE,
                progress = FALSE)
mapping <- read_csv(mapping_path, col_types = cols(.default = col_character()),
                    show_col_types = FALSE, progress = FALSE)
cases <- prepare_cases(raw, mapping)
stopifnot(nrow(cases) == n_distinct(cases$case_id))
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)

main_cases <- cases |> filter(occurred_date >= as.Date("2016-01-01"),
                             occurred_date <= as.Date("2025-12-31"))
# A record-free month is an unknown-coverage signal, not an automatic zero.
coverage <- tibble(month_start = seq(as.Date("2016-01-01"),
                                     as.Date("2025-12-01"), by = "month")) |>
  left_join(count(main_cases, month_start, name = "all_case_count"), by = "month_start") |>
  mutate(all_case_count = replace_na(all_case_count, 0L),
         records_present = all_case_count > 0L)
if (any(!coverage$records_present)) {
  stop("At least one main-analysis month has no cases; review coverage before analysis.")
}
write_crime_table(coverage, "calendar_coverage.csv")

selected_crime <- main_cases |> filter(include_crime)
selected_spatial <- main_cases |> filter(include_spatial)
valid_zip <- !is.na(selected_spatial$zip) & nzchar(selected_spatial$zip)
flow <- tibble(
  step = c("raw_statute_rows", "unique_cases_all_dates", "main_window_all_cases",
           "selected_crime_main_window", "spatial_category_cases_main_window",
           "spatial_cases_with_reported_zip", "spatial_cases_missing_zip",
           "cases_in_2026_audit_only"),
  n = c(nrow(raw), nrow(cases), nrow(main_cases), nrow(selected_crime),
        nrow(selected_spatial), sum(valid_zip), sum(!valid_zip), sum(cases$year == 2026L)),
  unit = c("rows", rep("cases", 7)),
  notes = c("Rows may represent separate statutes for the same case.",
            "One row per case; within-case identifying fields checked for agreement.",
            "2016-01-01 through 2025-12-31; records in all months do not prove complete reporting.",
            "Included according to the versioned category mapping.",
            "Four selected property-crime groups; not all possible property offences.",
            "All non-missing reported ZIP labels retained; no municipal-boundary claim.",
            "Excluded from spatial denominators only, retained in temporal analysis.",
            "Excluded from all period comparisons; latest year may be incomplete.")
)
write_crime_table(flow, "audit_flow.csv")

raw_year_counts <- raw |>
  transmute(case_id = trimws(.data[["Case Number"]])) |>
  left_join(select(cases, case_id, year), by = "case_id") |>
  count(year, name = "raw_statute_rows")
annual_audit <- cases |>
  group_by(year) |>
  summarise(all_cases = n(), selected_crime_cases = sum(include_crime),
            spatial_category_cases = sum(include_spatial),
            months_with_records = n_distinct(month),
            first_date = min(occurred_date), last_date = max(occurred_date),
            missing_zip_cases = sum(is.na(zip) | !nzchar(zip)),
            missing_block_cases = sum(is.na(block_address) | !nzchar(block_address)),
            .groups = "drop") |>
  left_join(raw_year_counts, by = "year") |>
  mutate(statute_rows_per_case = raw_statute_rows / all_cases,
         main_analysis_year = year >= 2016L & year <= 2025L)
write_crime_table(annual_audit, "audit_year.csv")

raw_type_counts <- raw |>
  transmute(incident_type = trimws(gsub("[[:space:]]+", " ", .data[["Incident Type"]]))) |>
  count(incident_type, name = "raw_statute_rows")
category_audit <- cases |>
  group_by(incident_type, crime_family, include_crime, include_spatial, spatial_group) |>
  summarise(cases_all_dates = n(),
            cases_main_window = sum(year >= 2016L & year <= 2025L),
            .groups = "drop") |>
  left_join(raw_type_counts, by = "incident_type") |>
  arrange(desc(cases_main_window), incident_type)
write_crime_table(category_audit, "category_counts.csv")
category_year_counts <- cases |>
  count(year, incident_type, name = "case_count") |>
  complete(year = sort(unique(cases$year)),
           incident_type = sort(unique(cases$incident_type)), fill = list(case_count = 0L)) |>
  left_join(distinct(cases, incident_type, crime_family, include_crime,
                     include_spatial, spatial_group), by = "incident_type") |>
  mutate(main_analysis_year = year >= 2016L & year <= 2025L) |>
  arrange(incident_type, year)
write_crime_table(category_year_counts, "category_year_counts.csv")

geographic_audit <- cases |>
  group_by(year, zip) |>
  summarise(all_cases = n(), spatial_category_cases = sum(include_spatial),
            spatial_missing_block_cases = sum(include_spatial &
              (is.na(block_address) | !nzchar(block_address))), .groups = "drop") |>
  mutate(zip_missing = is.na(zip) | !nzchar(zip),
         main_analysis_year = year >= 2016L & year <= 2025L) |>
  arrange(year, zip)
write_crime_table(geographic_audit, "geographic_audit.csv")

# Audit case multiplicity separately from the case-level analytical dataset.
case_multiplicity <- raw |>
  transmute(case_id = trimws(.data[["Case Number"]])) |>
  count(case_id, name = "statute_rows") |>
  count(statute_rows, name = "number_of_cases") |>
  arrange(statute_rows)
write_crime_table(case_multiplicity, "case_multiplicity.csv")
saveRDS(cases, "data/processed/cases.rds")
message("Cleaned ", nrow(raw), " statute rows into ", nrow(cases),
        " cases. Main window contains ", nrow(selected_crime), " selected crime cases.")
