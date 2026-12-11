# RQ2: Distribution of selected property cases across reported ZIP labels.
# Run from crime/: Rscript RQ2_space/crime_rq2.R
# ZIP labels are used as recorded; no claim is made about municipal boundaries.
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
})
source("shared/crime_processing.R")
source("shared/crime_plotting.R")
if (!file.exists("data/processed/cases.rds")) stop("Run scripts/01_clean.R first.")
cases <- readRDS("data/processed/cases.rds")
main_cases <- cases |> filter(year >= 2016L, year <= 2025L)
spatial_cases <- main_cases |> filter(include_spatial)
if (nrow(spatial_cases) == 0L) stop("No selected property cases in the main window.")
# Freeze one candidate universe for every period, including low-frequency labels.
reported_zips <- sort(unique(main_cases$zip[!is.na(main_cases$zip) & nzchar(main_cases$zip)]))
if (length(reported_zips) < 8L) stop("Fewer than eight reported ZIP labels: review sensitivity design.")
zip_table <- zip_summary(spatial_cases, scheme = "main", eligible_zips = reported_zips)
tracked <- track_baseline_hotspots(zip_table, k = 3L) |>
  left_join(select(period_definitions("main"), period, months), by = "period")
baseline_table <- tracked |>
  filter(period == "2016-2019") |>
  arrange(rank, zip)
baseline_order <- baseline_table$zip
baseline_zips <- baseline_table |> filter(baseline_hotspot) |> pull(zip)
reduced_zips <- head(baseline_order, 8L)
if (!all(baseline_zips %in% reduced_zips)) stop("Baseline top three must belong to baseline top eight.")
write_crime_table(tracked, "zip_period.csv")

hotspots <- tracked |>
  filter(baseline_hotspot) |>
  mutate(period = factor(period, levels = crime_main_periods)) |>
  arrange(period, match(zip, baseline_zips)) |>
  mutate(period = as.character(period))
write_crime_table(hotspots, "baseline_hotspots.csv")
combined <- tracked |>
  group_by(period) |>
  summarise(baseline_count = sum(n[baseline_hotspot]), months = first(months),
            denominator_cases = sum(n), .groups = "drop") |>
  rename(n = baseline_count) |>
  mutate(monthly_mean = n / months,
         share = if_else(denominator_cases > 0, n / denominator_cases, NA_real_),
         baseline_zips = paste(baseline_zips, collapse = ";")) |>
  arrange(match(period, crime_main_periods))
write_crime_table(combined, "baseline_hotspot_combined.csv")

# Track location missingness independently; temporal analyses retain these cases.
spatial_coverage <- spatial_cases |>
  mutate(period = assign_period(occurred_date, "main"),
         zip_missing = is.na(zip) | !nzchar(zip),
         block_missing = is.na(block_address) | !nzchar(block_address)) |>
  group_by(period) |>
  summarise(selected_property_cases = n(), missing_zip_cases = sum(zip_missing),
            missing_block_cases = sum(block_missing), .groups = "drop") |>
  mutate(missing_zip_share = missing_zip_cases / selected_property_cases,
         missing_block_share = missing_block_cases / selected_property_cases) |>
  arrange(match(period, crime_main_periods))
write_crime_table(spatial_coverage, "spatial_coverage.csv")

valid_spatial <- spatial_cases |> filter(!is.na(zip), nzchar(zip))
zip_year <- valid_spatial |>
  count(year, zip, name = "n") |>
  complete(year = 2016:2025, zip = reported_zips, fill = list(n = 0L)) |>
  group_by(year) |>
  mutate(denominator_cases = sum(n),
         share = if_else(denominator_cases > 0L, n / denominator_cases, NA_real_)) |>
  ungroup() |>
  mutate(baseline_hotspot = zip %in% baseline_zips) |>
  arrange(year, match(zip, baseline_order))
write_crime_table(zip_year, "zip_year.csv")

spatial_groups <- sort(unique(spatial_cases$spatial_group))
if (anyNA(spatial_groups) || any(!nzchar(spatial_groups))) stop("Included spatial cases need a spatial group.")
zip_type <- bind_rows(lapply(spatial_groups, function(group_name) {
  zip_summary(filter(spatial_cases, spatial_group == group_name),
              scheme = "main", eligible_zips = reported_zips) |>
    mutate(spatial_group = group_name)
}))
write_crime_table(zip_type, "zip_by_type.csv")

# Denominator sensitivity keeps the original top-three list unchanged.
# Restriction to the baseline top eight checks low-count labels, not city boundaries.
sensitivity <- bind_rows(lapply(c("all_reported_zips", "baseline_top8_zips"), function(scope_name) {
  candidate_set <- if (scope_name == "all_reported_zips") reported_zips else reduced_zips
  summary_table <- zip_summary(spatial_cases, scheme = "main", eligible_zips = candidate_set)
  summary_table |>
    group_by(period) |>
    summarise(baseline_top3_cases = sum(n[zip %in% baseline_zips]),
              denominator_cases = sum(n), months = first(months), .groups = "drop") |>
    mutate(scope = scope_name, candidate_zip_count = length(candidate_set),
           baseline_top3_share = if_else(denominator_cases > 0,
                           baseline_top3_cases / denominator_cases, NA_real_),
           baseline_top3_monthly_mean = baseline_top3_cases / months,
           candidate_zips = paste(candidate_set, collapse = ";"))
})) |>
  left_join(select(combined, period, all_reported_zip_cases = denominator_cases,
                   all_reported_zip_top3_share = share), by = "period") |>
  mutate(excluded_cases = all_reported_zip_cases - denominator_cases,
         excluded_share = excluded_cases / all_reported_zip_cases,
         share_difference_pp = 100 * (baseline_top3_share - all_reported_zip_top3_share)) |>
  arrange(scope, match(period, crime_main_periods))
write_crime_table(sensitivity, "spatial_sensitivity.csv")

p_zip <- ggplot(tracked |>
                  mutate(zip = factor(zip, levels = rev(baseline_order)),
                         period = factor(period, levels = crime_main_periods)),
                aes(monthly_mean, zip, fill = period)) +
  geom_col(width = 0.7) +
  facet_wrap(~period, nrow = 1) +
  scale_fill_manual(values = crime_period_colours, guide = "none") +
  scale_x_continuous(labels = crime_count_labels, expand = expansion(mult = c(0, 0.08))) +
  labs(title = "Selected property cases by reported ZIP label",
       subtitle = "All reported ZIP labels retained; rows ordered by 2016–2019 case counts",
       x = "Mean cases per calendar month", y = "Reported ZIP label",
       caption = "Same horizontal scale in all panels. Categories: vehicle break-ins, vehicle theft, building burglary and other theft.\nZIP labels are recorded attributes, not verified city boundaries or estimates of residents' crime risk.") +
  crime_theme() + theme(panel.grid.major.y = element_blank())
save_crime_plot(p_zip, "zip_period.png", 12, 7.8)

zip_axis_labels <- setNames(ifelse(baseline_order %in% baseline_zips,
                                   paste0(baseline_order, " *"), baseline_order), baseline_order)
p_year <- ggplot(zip_year |>
                   mutate(zip = factor(zip, levels = rev(baseline_order))),
                 aes(factor(year), zip, fill = share)) +
  geom_tile(colour = "white", linewidth = 0.35) +
  scale_y_discrete(labels = zip_axis_labels) +
  scale_fill_gradient(low = "#F1F5F5", high = "#116F76",
                      labels = crime_percent_labels, name = "Annual share") +
  guides(fill = guide_colourbar(title.position = "top", barwidth = grid::unit(9, "cm"))) +
  labs(title = "How spatial concentration changed over time",
       subtitle = "Share of each year's selected property cases with a reported ZIP label",
       x = NULL, y = "Reported ZIP label",
       caption = "An asterisk identifies a ZIP selected in the baseline top three, using 2016–2019 only.\nA low share is not evidence of low individual risk; all reported ZIP labels remain in the denominator.") +
  crime_theme() + theme(panel.grid = element_blank())
save_crime_plot(p_year, "zip_year_heatmap.png", 11, 7.8)

tracking_plot <- bind_rows(
  hotspots |> transmute(period, series = paste("ZIP", zip), share, combined = FALSE),
  combined |> transmute(period, series = "Baseline top 3 combined", share, combined = TRUE)
) |>
  mutate(period = factor(period, levels = crime_main_periods),
         series = factor(series, levels = c(paste("ZIP", baseline_zips), "Baseline top 3 combined")))
tracking_colours <- setNames(c("#267C86", "#BA8645", "#71849A", "#263B4A"),
                             levels(tracking_plot$series))
p_tracking <- ggplot(tracking_plot, aes(period, share, group = series,
                                        colour = series, linetype = combined)) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 2.8) +
  scale_colour_manual(values = tracking_colours) +
  scale_linetype_manual(values = c("FALSE" = "solid", "TRUE" = "dashed"), guide = "none") +
  scale_y_continuous(labels = crime_percent_labels, limits = c(0, 1),
                     breaks = seq(0, 1, 0.2), expand = expansion(mult = c(0, 0.02))) +
  labs(title = "Tracking the original top-three ZIP labels",
       subtitle = paste("Selected using 2016–2019 only:", paste(baseline_zips, collapse = ", ")),
       x = NULL, y = "Share of selected property cases with a ZIP label",
       caption = "The baseline list is held fixed when evaluating both later windows. Baseline rank ties use ZIP-label order.\nThis evaluates concentration in recorded cases; it does not establish a prediction model or causal mechanism.") +
  crime_theme()
save_crime_plot(p_tracking, "baseline_hotspot_tracking.png", 11, 6)

p_sensitivity <- ggplot(sensitivity |>
                         mutate(period = factor(period, levels = rev(crime_main_periods)),
                                scope_label = factor(scope,
                                  levels = c("all_reported_zips", "baseline_top8_zips"),
                                  labels = c("All reported ZIP labels", "Baseline top eight only"))),
                       aes(baseline_top3_share, period, colour = scope_label)) +
  geom_point(position = position_dodge(width = 0.45), size = 3.1) +
  scale_colour_manual(values = c("All reported ZIP labels" = "#126B72",
                                 "Baseline top eight only" = "#C2853B")) +
  scale_x_continuous(labels = crime_percent_labels, limits = c(0, 1),
                     breaks = seq(0, 1, 0.2)) +
  labs(title = "Sensitivity to low-count ZIP labels in the denominator",
       subtitle = "The same baseline top-three ZIP labels are tracked in both calculations",
       x = "Combined baseline top-three share", y = NULL,
       caption = "The top eight are selected once using 2016–2019 counts. Exclusions and percentage-point differences are in spatial_sensitivity.csv.\nThis is a denominator check, not validation of ZIP codes or Berkeley's municipal boundary.") +
  crime_theme() + theme(panel.grid.major.y = element_blank())
save_crime_plot(p_sensitivity, "spatial_sensitivity.png", 11.5, 4.7)
# Within-type composition retains all candidate ZIP labels in every column.
type_order <- c("Vehicle break-ins", "Vehicle theft", "Building burglary", "Other theft")
type_heatmap <- zip_type |>
  filter(period == "2022-2025") |>
  mutate(zip = factor(zip, levels = rev(baseline_order)),
         spatial_group = factor(spatial_group, levels = type_order),
         label = if_else(share >= 0.05, paste0(round(100 * share, 1), "%"), ""))
p_type <- ggplot(type_heatmap, aes(spatial_group, zip, fill = share)) +
  geom_tile(colour = "white", linewidth = 0.4) +
  geom_text(aes(label = label, colour = share >= 0.18), size = 3.1) +
  scale_colour_manual(values = c("FALSE" = "#203C46", "TRUE" = "white"), guide = "none") +
  scale_y_discrete(labels = zip_axis_labels) +
  scale_fill_gradient(low = "#F1F5F5", high = "#116F76",
                      limits = c(0, max(type_heatmap$share)),
                      labels = crime_percent_labels) +
  guides(fill = guide_colourbar(barwidth = grid::unit(9, "cm"))) +
  labs(title = "ZIP profiles by property-crime type",
       subtitle = "2022–2025; shares within each selected property-crime group",
       x = NULL, y = "Reported ZIP label",
       caption = "Each column sums to 100% across all reported ZIP labels. Asterisks mark the baseline top-three labels; cells at least 5% are labelled.\nOne colour scale is shared by all four groups. Recorded ZIP attributes are not verified boundaries or per-person risk estimates.") +
  crime_theme() + theme(panel.grid = element_blank())
save_crime_plot(p_type, "zip_type_heatmap.png", 11.5, 7.8)

message("RQ2 complete. Fixed baseline top three: ", paste(baseline_zips, collapse = ", "),
        ". All ", length(reported_zips), " reported ZIP labels retained in primary results.")
