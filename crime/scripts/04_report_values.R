# Produce compact, reproducible narrative inputs from the saved summary tables.
# This script never reads raw records. Run after the temporal and spatial stages.
suppressPackageStartupMessages({library(dplyr); library(readr); library(tidyr)})
read_result <- function(name) read_csv(file.path("tables", name), show_col_types = FALSE)
flow <- read_result("audit_flow.csv")
totals <- read_result("period_total.csv")
effects <- read_result("period_effects.csv")
families <- read_result("period_family.csv")
sensitivity <- read_result("temporal_sensitivity.csv")
hotspots <- read_result("baseline_hotspot_combined.csv")
spatial_sensitivity <- read_result("spatial_sensitivity.csv")
audit_year <- read_result("audit_year.csv")
values <- tibble(key = character(), value = character())
add_value <- function(key, value) {
  stopifnot(length(value) == 1L, !is.na(value), !key %in% values$key)
  values <<- bind_rows(values, tibble(key = key, value = as.character(value)))
}
fmt <- function(x, digits = 1) formatC(x, digits = digits, format = "f", big.mark = ",")
for (i in seq_len(nrow(flow))) add_value(flow$step[i], fmt(flow$n[i], 0))
periods <- c("2016-2019", "2020-2021", "2022-2025")
labels <- c("baseline", "middle", "later")
for (i in seq_along(periods)) {
  t <- filter(totals, period == periods[i]); stopifnot(nrow(t) == 1L)
  e <- filter(effects, period == periods[i], category == "All selected crime")
  h <- filter(hotspots, period == periods[i]); stopifnot(nrow(h) == 1L)
  add_value(paste0("mean_", labels[i]), fmt(t$monthly_mean))
  add_value(paste0("change_", labels[i]), fmt(e$change_from_baseline_pct))
  add_value(paste0("hotspot_share_", labels[i]), fmt(100 * h$share))
  for (family in c("Property-related", "Violence-related", "Other selected offenses")) {
    tag <- c("Property-related"="property", "Violence-related"="violence", "Other selected offenses"="other")[[family]]
    f <- filter(families, period == periods[i], category == family)
    fe <- filter(effects, period == periods[i], category == family)
    add_value(paste0(tag, "_mean_", labels[i]), fmt(f$monthly_mean))
    add_value(paste0(tag, "_share_", labels[i]), fmt(100 * f$share))
    add_value(paste0(tag, "_change_", labels[i]), fmt(fe$change_from_baseline_pct))
    add_value(paste0(tag, "_share_change_", labels[i]), fmt(fe$share_change_from_baseline_pp))
  }
}
for (position in 2:3) {
  s <- filter(sensitivity, scheme == "equal", category == "All selected crime", period_position == position)
  add_value(paste0("equal_change_", labels[position]), fmt(s$change_from_baseline_pct))
  add_value(paste0("equal_mean_", labels[position]), fmt(s$monthly_mean))
}
add_value("hotspot_zips", gsub(";", ", ", hotspots$baseline_zips[1]))
add_value("hotspot_share_change_pp", fmt(100 * (hotspots$share[3] - hotspots$share[1])))
add_value("spatial_sensitivity_max_pp", fmt(max(abs(spatial_sensitivity$share_difference_pp)), 2))
add_value("spatial_sensitivity_max_excluded_pct", fmt(100 * max(spatial_sensitivity$excluded_share), 2))
add_value("raw_block_missing", fmt(sum(audit_year$missing_block_cases), 0))
add_value("raw_block_missing_pct", fmt(100 * sum(audit_year$missing_block_cases) / sum(audit_year$all_cases), 2))
write_csv(values, "tables/report_values.csv")

# Incident-label contrasts expose heterogeneity within the broad families.
incident <- read_result("period_incident_type.csv")
base <- incident |> filter(period == periods[1]) |> select(category, baseline_monthly_mean = monthly_mean)
contrast <- incident |> filter(period == periods[3]) |>
  select(category, later_monthly_mean = monthly_mean) |> left_join(base, by = "category") |>
  mutate(monthly_difference = later_monthly_mean - baseline_monthly_mean,
         change_pct = if_else(baseline_monthly_mean > 0, 100 * monthly_difference / baseline_monthly_mean, NA_real_)) |>
  arrange(desc(abs(monthly_difference)))
write_csv(contrast, "tables/report_incident_changes.csv")

# Use within-type denominators to compare where each category is concentrated.
by_type <- read_result("zip_by_type.csv")
type_hotspots <- by_type |> filter(period == periods[3], rank <= 3) |>
  arrange(spatial_group, rank) |>
  select(spatial_group, zip, n, share, rank) |> mutate(share_pct = 100 * share) |> select(-share)
write_csv(type_hotspots, "tables/report_type_hotspots.csv")

# Preformat the small narrative tables without any raw-data computations in report.
period_report <- totals |> select(period, n, months, monthly_mean) |>
  left_join(effects |> filter(category == "All selected crime") |>
              select(period, change_from_baseline_pct), by = "period")
write_csv(period_report, "tables/report_period_summary.csv")
message("Narrative inputs saved from summary tables.")
