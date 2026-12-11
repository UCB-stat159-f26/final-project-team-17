# RQ1: Recorded crime counts and composition across declared calendar windows.
# Run from crime/: Rscript RQ1_time/crime_rq1.R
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
# Check all-case coverage before interpreting empty crime-category cells as zeros.
observed_months <- sort(unique(main_cases$month_start))
expected_months <- seq(as.Date("2016-01-01"), as.Date("2025-12-01"), by = "month")
if (!identical(as.Date(observed_months), expected_months)) {
  stop("All-case monthly coverage differs from the declared main calendar window.")
}
crime_cases <- main_cases |> filter(include_crime)
if (nrow(crime_cases) == 0L) stop("No included crime cases in the main window.")
family_colours <- crime_palette(crime_cases$crime_family)
monthly_family <- monthly_counts(crime_cases, group_col = "crime_family")
monthly_total <- monthly_family |>
  group_by(month_start) |>
  summarise(n = sum(n), .groups = "drop") |>
  arrange(month_start) |>
  mutate(trailing_12_month_mean = as.numeric(stats::filter(n, rep(1 / 12, 12), sides = 1)))
write_crime_table(monthly_total, "monthly_total.csv")
write_crime_table(monthly_family, "monthly_family.csv")

period_family <- period_summary(crime_cases, scheme = "main", group_col = "crime_family")
period_total <- period_summary(mutate(crime_cases, analysis_total = "All selected crime"),
                               scheme = "main", group_col = "analysis_total")
period_incident <- period_summary(crime_cases, scheme = "main", group_col = "incident_type")
write_crime_table(period_total, "period_total.csv")
write_crime_table(period_family, "period_family.csv")
write_crime_table(period_incident, "period_incident_type.csv")

# Rate changes compare monthly counts; share changes use percentage points.
period_effects <- bind_rows(period_total, period_family) |>
  left_join(bind_rows(period_total, period_family) |>
              filter(period == "2016-2019") |>
              select(category, baseline_monthly_mean = monthly_mean, baseline_share = share),
            by = "category") |>
  mutate(change_from_baseline_pct = if_else(baseline_monthly_mean > 0,
              100 * (monthly_mean / baseline_monthly_mean - 1), NA_real_),
         share_change_from_baseline_pp = 100 * (share - baseline_share))
write_crime_table(period_effects, "period_effects.csv")

# Sensitivity: equal two-year windows, keeping the same snapshot and crime mapping.
sensitivity <- bind_rows(lapply(c("main", "equal"), function(scheme_name) {
  bind_rows(period_summary(crime_cases, scheme = scheme_name, group_col = "crime_family"),
            period_summary(mutate(crime_cases, analysis_total = "All selected crime"),
                           scheme = scheme_name, group_col = "analysis_total")) |>
    mutate(scheme = scheme_name,
           period_position = match(period, period_definitions(scheme_name)$period))
})) |>
  group_by(scheme, category) |>
  arrange(period_position, .by_group = TRUE) |>
  mutate(baseline_monthly_mean = first(monthly_mean),
         change_from_baseline_pct = if_else(baseline_monthly_mean > 0,
             100 * (monthly_mean / baseline_monthly_mean - 1), NA_real_)) |>
  ungroup()
write_crime_table(sensitivity, "temporal_sensitivity.csv")

break_dates <- as.Date(c("2020-01-01", "2022-01-01"))
p_monthly <- ggplot(monthly_total, aes(month_start, n)) +
  geom_vline(xintercept = break_dates, colour = "#AEB8BE", linetype = "dashed") +
  geom_line(aes(colour = "Monthly count"), linewidth = 0.45, alpha = 0.75) +
  geom_line(aes(y = trailing_12_month_mean, colour = "Trailing 12-month mean"),
            linewidth = 1.05, na.rm = TRUE) +
  scale_colour_manual(values = c("Monthly count" = "#93AFC1",
                                 "Trailing 12-month mean" = "#126B72")) +
  scale_x_date(breaks = seq(as.Date("2016-01-01"), as.Date("2025-01-01"), by = "year"), date_labels = "%Y", expand = expansion(mult = c(0.01, 0.01))) +
  scale_y_continuous(labels = crime_count_labels, limits = c(0, NA),
                     expand = expansion(mult = c(0, 0.07))) +
  labs(title = "Recorded crime cases by month",
       subtitle = "Selected crime categories; one count per case, 2016–2025",
       x = NULL, y = "Cases per month",
       caption = "Dashed lines mark study-window boundaries. The first 11 months have no trailing mean.\nRecorded cases do not measure all crimes or establish a causal effect of the pandemic.") +
  crime_theme()
save_crime_plot(p_monthly, "monthly_total.png", 11, 5.7)

p_family <- ggplot(monthly_family, aes(month_start, n, colour = category)) +
  geom_vline(xintercept = break_dates, colour = "#C0C8CD", linetype = "dashed") +
  geom_line(linewidth = 0.55) +
  facet_wrap(~category, scales = "free_y", ncol = 2) +
  scale_colour_manual(values = family_colours, guide = "none") +
  scale_x_date(breaks = seq(as.Date("2016-01-01"), as.Date("2024-01-01"), by = "2 years"), date_labels = "%Y") +
  scale_y_continuous(labels = crime_count_labels, limits = c(0, NA)) +
  labs(title = "Monthly trends differ across crime families",
       subtitle = "Panels use separate vertical scales to show each family's temporal pattern",
       x = NULL, y = "Cases per month",
       caption = "Study categories are defined in category_mapping.csv; each case contributes to one family.\nDashed lines mark January 2020 and January 2022. Changes are descriptive.") +
  crime_theme()
save_crime_plot(p_family, "monthly_by_family.png", 11,
                 max(5.5, 2.5 * ceiling(length(family_colours) / 2) + 1))

composition <- period_family |>
  mutate(period = factor(period, levels = crime_main_periods))
p_composition <- ggplot(composition, aes(period, share, fill = category)) +
  geom_col(width = 0.62, colour = "white", linewidth = 0.3) +
  geom_text(aes(label = paste0(round(100 * share, 1), "%")),
            position = position_stack(vjust = 0.5), colour = "white", size = 3.6) +
  scale_fill_manual(values = family_colours) +
  scale_y_continuous(labels = crime_percent_labels, breaks = seq(0, 1, 0.25),
                     expand = expansion(mult = c(0, 0.03))) +
  labs(title = "Composition of recorded crime cases",
       subtitle = "Within-window shares of the same selected crime categories",
       x = NULL, y = "Share of selected crime cases",
       caption = "Shares describe composition, not absolute volume. See period_family.csv for monthly averages.\nWindows contain 48, 24 and 48 calendar months, respectively.") +
  crime_theme()
save_crime_plot(p_composition, "period_composition.png", 9.8, 6)

period_plot <- bind_rows(period_total, period_family) |>
  mutate(period = factor(period, levels = crime_main_periods))
p_period <- ggplot(period_plot, aes(period, monthly_mean, fill = period)) +
  geom_col(width = 0.65) +
  facet_wrap(~category, scales = "free_y", ncol = 2) +
  scale_fill_manual(values = crime_period_colours, guide = "none") +
  scale_y_continuous(labels = crime_count_labels, expand = expansion(mult = c(0, 0.1))) +
  labs(title = "Average monthly crime counts across study windows",
       subtitle = "Calendar-month averages make unequal window lengths comparable",
       x = NULL, y = "Mean cases per calendar month",
       caption = "Panels use separate vertical scales. Calendar coverage does not guarantee complete reporting.\nNo population or exposure denominator is available for a crime-risk estimate.") +
  crime_theme()
save_crime_plot(p_period, "period_monthly_means.png", 11,
                 max(6, 2.5 * ceiling(n_distinct(period_plot$category) / 2) + 1))

sensitivity_plot <- sensitivity |>
  filter(period_position > 1L) |>
  mutate(comparison = factor(if_else(period_position == 2L, "2020–2021", "Later window"),
                             levels = c("2020–2021", "Later window")),
         scheme_label = factor(scheme, levels = c("main", "equal"),
                               labels = c("Main windows", "Equal two-year windows")),
         category = factor(category, levels = rev(c("All selected crime", sort(unique(crime_cases$crime_family))))))
p_sensitivity <- ggplot(sensitivity_plot,
                        aes(change_from_baseline_pct, category, colour = scheme_label)) +
  geom_vline(xintercept = 0, colour = "#9EABB2", linetype = "dashed") +
  geom_point(position = position_dodge(width = 0.5), size = 2.7) +
  facet_wrap(~comparison, nrow = 1) +
  scale_colour_manual(values = c("Main windows" = "#126B72", "Equal two-year windows" = "#C2853B")) +
  labs(title = "Sensitivity to the choice of comparison windows",
       subtitle = "Change in mean monthly counts relative to each scheme's baseline",
       x = "Change from baseline (%)", y = NULL,
       caption = "Main: 2016–2019 / 2020–2021 / 2022–2025. Equal: 2018–2019 / 2020–2021 / 2022–2023.\nBoth comparisons use the same case-level data and category definitions; neither identifies a causal effect.") +
  crime_theme() + theme(panel.grid.major.y = element_blank())
save_crime_plot(p_sensitivity, "temporal_sensitivity.png", 12, 5.9)
message("RQ1 complete: monthly, period, composition and sensitivity tables and figures saved.")
