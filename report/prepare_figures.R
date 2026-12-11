# Prepare the eleven figures used by the main narrative.
# Run from the repository root: Rscript --vanilla report/prepare_figures.R
# Saved module summaries are read without modification. Collision summaries are
# reconstructed with the original processing functions and calendar-day divisor.
# Output: report/figures/*.svg. No original module output is overwritten.

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(readr)
})

# Return the repository root from this script's path, or the caller's root cwd.
repository_root <- function() {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) == 1L) {
    script <- normalizePath(sub("^--file=", "", file_arg), mustWork = TRUE)
    if (basename(script) == "prepare_figures.R") return(dirname(dirname(script)))
  }
  if (file.exists("report/prepare_figures.R")) return(normalizePath("."))
  stop("Run this script from the repository root, or provide its full path.")
}

# Read one existing CSV; fail explicitly if its required columns are absent.
read_summary <- function(root, path, required) {
  result <- read_csv(file.path(root, path), show_col_types = FALSE,
                     progress = FALSE, name_repair = "minimal")
  absent <- setdiff(required, names(result))
  if (length(absent)) stop(path, " is missing columns: ", paste(absent, collapse = ", "))
  result
}

# Compare numeric vectors, allowing only floating-point roundoff (absolute 1e-10).
assert_close <- function(observed, expected, label) {
  if (length(observed) != length(expected) ||
      anyNA(observed) || anyNA(expected) ||
      any(abs(as.numeric(observed) - as.numeric(expected)) > 1e-10)) {
    stop("Figure validation failed: ", label)
  }
  invisible(TRUE)
}

# Shared appearance: readable at an approximately 800-pixel report width.
report_theme <- function() {
  theme_minimal(base_size = 16, base_family = "sans") +
    theme(
      text = element_text(colour = "#24343C"),
      axis.text = element_text(colour = "#43535B", size = 13),
      axis.title = element_text(size = 15),
      axis.title.x = element_text(margin = margin(t = 10)),
      axis.title.y = element_text(margin = margin(r = 10)),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#E3E8EB", linewidth = 0.35),
      panel.grid.major.x = element_blank(),
      legend.position = "top",
      legend.justification = "left",
      legend.title = element_blank(),
      legend.text = element_text(size = 13),
      legend.key.width = grid::unit(1.35, "lines"),
      legend.margin = margin(b = 7),
      plot.margin = margin(12, 16, 12, 12),
      plot.background = element_rect(fill = "white", colour = NA)
    )
}

# Write one SVG with an explicit size; return the plot for optional local review.
save_report_plot <- function(plot, filename, root, height = 5.0) {
  output <- file.path(root, "report", "figures", filename)
  ggsave(output, plot, device = svglite::svglite, width = 9.6,
         height = height, units = "in", bg = "white")
  message("Wrote ", file.path("report", "figures", filename))
  plot
}

# Validate the saved evidence and return a named list of the eleven exported plots.
prepare_report_figures <- function(root = repository_root()) {
  if (!requireNamespace("svglite", quietly = TRUE)) stop("Package svglite is required.")
  # Original collision helpers require English weekdays; restore the caller's locale.
  original_locale <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", original_locale), add = TRUE)
  if (!nzchar(Sys.setlocale("LC_TIME", "C"))) stop("Unable to set the portable C time locale.")
  dir.create(file.path(root, "report", "figures"), recursive = TRUE, showWarnings = FALSE)
  teal <- "#176D81"
  amber <- "#C47A2C"
  purple <- "#7D609A"
  ink <- "#24343C"
  muted <- "#96ABB5"
  counts <- scales::label_comma(accuracy = 1)
  percentages <- scales::label_percent(accuracy = 1)
  hour_labels <- c("12 am", paste(1:11, "am"), "12 pm", paste(1:11, "pm"))
  hour_breaks <- c(0, 3, 6, 9, 12, 15, 18, 21)
  weekdays_order <- c("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
  plots <- list()

  # 1. Input: Calls' hourly means and daily P10/P90, not the bootstrap mean CI.
  hourly <- read_summary(root, "calls/results/calls_hourly_profile.csv",
                         c("hour", "mean", "p10", "p90")) |>
    mutate(hour_number = match(hour, hour_labels) - 1L) |>
    arrange(hour_number)
  stopifnot(nrow(hourly) == 24L, identical(hourly$hour_number, 0:23),
            all(hourly$p10 <= hourly$p90), all(hourly$mean >= 0))
  p <- ggplot(hourly, aes(hour_number, mean)) +
    geom_ribbon(aes(ymin = p10, ymax = p90, fill = "Middle 80% of days"), alpha = 0.16) +
    geom_line(aes(colour = "Mean"), linewidth = 1.05) +
    geom_point(colour = teal, size = 2.1) +
    scale_colour_manual(values = c(Mean = teal)) +
    scale_fill_manual(values = c("Middle 80% of days" = teal)) +
    guides(colour = guide_legend(order = 1), fill = guide_legend(order = 2)) +
    scale_x_continuous(breaks = hour_breaks, labels = hour_labels[hour_breaks + 1L],
                       limits = c(0, 23), expand = expansion(mult = c(0.01, 0.01))) +
    scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Hour of day", y = "Calls per hour") + report_theme()
  plots$calls_hourly_overall <- save_report_plot(p, "calls_hourly_overall.svg", root)

  # 2. Input: the original top-ten type table; all types remain in denominators.
  types <- read_summary(root, "calls/results/calls_types_day_night.csv",
                        c("call_label", "day_n", "night_n", "day_pct", "night_pct", "diff_pp"))
  assert_close(types$day_pct, 100 * types$day_n / sum(types$day_n), "day-call shares")
  assert_close(types$night_pct, 100 * types$night_n / sum(types$night_n), "night-call shares")
  assert_close(types$diff_pp, types$night_pct - types$day_pct, "call-share differences")
  stopifnot(nrow(types) == 11L, sum(types$call_label == "All other types") == 1L)
  display_types <- types |> filter(call_label != "All other types") |> arrange(diff_pp) |>
    mutate(call_label = factor(call_label, levels = call_label))
  points <- display_types |> select(call_label, Day = day_pct, Night = night_pct) |>
    pivot_longer(c(Day, Night), names_to = "time_block", values_to = "percent")
  p <- ggplot(display_types, aes(y = call_label)) +
    geom_segment(aes(x = day_pct / 100, xend = night_pct / 100, yend = call_label),
                 colour = "#BDC8CE", linewidth = 1) +
    geom_point(data = points, aes(x = percent / 100, colour = time_block, shape = time_block), size = 3.3) +
    scale_colour_manual(values = c(Day = teal, Night = amber),
                        labels = c(Day = "Day (6 am to 6 pm)", Night = "Night (6 pm to 6 am)")) +
    scale_shape_manual(values = c(Day = 16, Night = 17),
                       labels = c(Day = "Day (6 am to 6 pm)", Night = "Night (6 pm to 6 am)")) +
    scale_x_continuous(limits = c(0, 0.13), breaks = seq(0, 0.12, 0.02), labels = percentages) +
    labs(x = "Share of calls within each time block", y = NULL) + report_theme() +
    theme(panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(colour = "#E3E8EB", linewidth = 0.35))
  plots$calls_types_day_night <- save_report_plot(p, "calls_types_day_night.svg", root, 5.8)

  # 3. Input: selected-case monthly totals and the saved trailing 12-month mean.
  monthly <- read_summary(root, "crime/tables/monthly_total.csv",
                          c("month_start", "n", "trailing_12_month_mean")) |>
    mutate(month_start = as.Date(month_start)) |> arrange(month_start)
  expected_months <- seq(as.Date("2016-01-01"), as.Date("2025-12-01"), by = "month")
  stopifnot(identical(monthly$month_start, expected_months), sum(monthly$n) == 91345,
            all(is.na(monthly$trailing_12_month_mean[1:11])))
  expected_mean <- as.numeric(stats::filter(monthly$n, rep(1 / 12, 12), sides = 1))
  assert_close(monthly$trailing_12_month_mean[12:120], expected_mean[12:120], "crime trailing mean")
  p <- ggplot(monthly, aes(month_start, n)) +
    geom_vline(xintercept = as.Date(c("2020-01-01", "2022-01-01")),
               colour = "#9AA7AF", linetype = "dashed", linewidth = 0.45) +
    geom_line(aes(colour = "Monthly count"), linewidth = 0.65) +
    geom_line(aes(y = trailing_12_month_mean, colour = "Trailing 12-month mean"),
              linewidth = 1.2, na.rm = TRUE) +
    scale_colour_manual(values = c("Monthly count" = muted, "Trailing 12-month mean" = teal)) +
    scale_x_date(breaks = seq(as.Date("2016-01-01"), as.Date("2025-01-01"), by = "year"),
                 date_labels = "%Y", expand = expansion(mult = c(0.01, 0.01))) +
    scale_y_continuous(labels = counts, limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Year", y = "Selected cases per month") + report_theme()
  plots$monthly_total <- save_report_plot(p, "monthly_total.svg", root)

  # 4. Inputs: fixed baseline ZIP shares plus their combined share; no re-ranking.
  hotspots <- read_summary(root, "crime/tables/baseline_hotspots.csv", c("period", "zip", "n", "share"))
  combined <- read_summary(root, "crime/tables/baseline_hotspot_combined.csv",
                           c("period", "n", "denominator_cases", "share", "baseline_zips"))
  period_levels <- c("2016-2019", "2020-2021", "2022-2025")
  combined <- combined |> arrange(match(period, period_levels))
  stopifnot(nrow(hotspots) == 9L, nrow(combined) == 3L,
            all(combined$baseline_zips == "94704;94710;94703"),
            setequal(as.character(hotspots$zip), c("94704", "94710", "94703")))
  assert_close(combined$n, c(15113, 6919, 15032), "baseline top-three counts")
  assert_close(combined$denominator_cases, c(23249, 11298, 24362), "spatial denominators")
  assert_close(combined$share, combined$n / combined$denominator_cases, "combined ZIP shares")
  individual_check <- hotspots |> left_join(select(combined, period, denominator_cases), by = "period")
  assert_close(individual_check$share, individual_check$n / individual_check$denominator_cases, "individual ZIP shares")
  combined_check <- hotspots |> group_by(period) |> summarise(n = sum(n), share = sum(share), .groups = "drop") |>
    arrange(match(period, period_levels))
  assert_close(combined_check$n, combined$n, "sum of fixed ZIP counts")
  assert_close(combined_check$share, combined$share, "sum of fixed ZIP shares")
  series_order <- c("ZIP 94704", "ZIP 94710", "ZIP 94703", "Top three combined")
  tracking <- bind_rows(
    hotspots |> transmute(period, share, series = paste("ZIP", zip)),
    combined |> transmute(period, share, series = "Top three combined")
  ) |> mutate(period = factor(period, levels = period_levels), series = factor(series, levels = series_order))
  p <- ggplot(tracking, aes(period, share, group = series, colour = series, linetype = series, shape = series)) +
    geom_line(linewidth = 1) + geom_point(size = 3) +
    geom_text(data = filter(tracking, series == "Top three combined"),
              aes(label = sprintf("%.1f%%", 100 * share)), vjust = -1, size = 4.2, show.legend = FALSE) +
    scale_colour_manual(values = setNames(c(teal, amber, purple, ink), series_order)) +
    scale_linetype_manual(values = setNames(c("solid", "solid", "solid", "dashed"), series_order)) +
    scale_shape_manual(values = setNames(c(16, 17, 15, 18), series_order)) +
    scale_x_discrete(labels = period_levels, expand = expansion(add = 0.45)) +
    scale_y_continuous(labels = percentages, limits = c(0, 0.72), breaks = seq(0, 0.7, 0.1),
                       expand = expansion(mult = c(0, 0))) +
    labs(x = "Study period", y = "Share of selected spatial cases") + report_theme()
  plots$baseline_hotspot_tracking <- save_report_plot(p, "baseline_hotspot_tracking.svg", root, 5.2)

  # 5. Inputs: within-group reason shares, checked against the saved person counts.
  reasons <- c("Traffic violation", "Reasonable suspicion", "Probable cause", "Other/not recorded")
  props <- read_summary(root, "stops/data/processed/rq1_reason_by_race_props.csv", c("PerceivedEthnicity", reasons))
  person_counts <- read_summary(root, "stops/data/processed/rq1_reason_by_race_counts.csv", c("PerceivedEthnicity", reasons))
  person_counts <- person_counts[match(props$PerceivedEthnicity, person_counts$PerceivedEthnicity), ]
  count_matrix <- as.matrix(person_counts[, reasons])
  assert_close(as.matrix(props[, reasons]), count_matrix / rowSums(count_matrix), "stop-reason shares")
  assert_close(rowSums(as.matrix(props[, reasons])), rep(1, nrow(props)), "stop-reason row sums")
  stopifnot(sum(count_matrix) == 10931, nrow(props) == 6L)
  # Match the original horizontal chart's ordering by traffic-violation share.
  props <- props |> arrange(.data[["Traffic violation"]])
  reason_long <- props |> mutate(PerceivedEthnicity = factor(PerceivedEthnicity, levels = PerceivedEthnicity)) |>
    pivot_longer(all_of(reasons), names_to = "reason", values_to = "share") |>
    mutate(reason = factor(reason, levels = reasons))
  p <- ggplot(reason_long, aes(share, PerceivedEthnicity, fill = reason)) +
    geom_col(width = 0.65, position = position_stack(reverse = TRUE)) +
    geom_text(aes(label = if_else(share >= 0.06, sprintf("%.1f%%", 100 * share), ""),
                  colour = reason == "Other/not recorded"),
              position = position_stack(reverse = TRUE, vjust = 0.5), size = 3.8, show.legend = FALSE) +
    scale_fill_manual(values = setNames(c(teal, amber, purple, "#D4DCE0"), reasons)) +
    scale_colour_manual(values = c("FALSE" = "white", "TRUE" = ink), guide = "none") +
    scale_x_continuous(labels = percentages, breaks = seq(0, 1, 0.2),
                       limits = c(0, 1), expand = expansion(mult = c(0, 0))) +
    scale_y_discrete(labels = function(x) vapply(x, function(label) paste(strwrap(label, width = 23), collapse = "\n"), character(1))) +
    guides(fill = guide_legend(nrow = 2, byrow = TRUE)) +
    labs(x = "Share of person-stop observations within each group", y = NULL) + report_theme() +
    theme(panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(colour = "#E3E8EB", linewidth = 0.35))
  plots$rq1_reason_by_race <- save_report_plot(p, "rq1_reason_by_race.svg", root, 5.6)

  # 6. Input: distinct-stop totals for each weekday-hour cell, not calendar rates.
  heatmap <- read_summary(root, "stops/data/processed/rq2_stops_by_day_hour.csv", c("stop_datetime", as.character(0:23)))
  daily_stops <- read_summary(root, "stops/data/processed/rq2_stops_by_day.csv", c("day_of_week", "stops"))
  hourly_stops <- read_summary(root, "stops/data/processed/rq2_stops_by_hour.csv", c("hour", "all_stops"))
  heatmap <- heatmap[match(weekdays_order, heatmap$stop_datetime), ]
  stop_matrix <- as.matrix(heatmap[, as.character(0:23)])
  stopifnot(nrow(heatmap) == 7L, sum(stop_matrix) == 10650)
  assert_close(rowSums(stop_matrix), daily_stops$stops[match(weekdays_order, daily_stops$day_of_week)], "stop heatmap weekday margins")
  assert_close(colSums(stop_matrix), hourly_stops$all_stops[match(0:23, hourly_stops$hour)], "stop heatmap hourly margins")
  heatmap_long <- heatmap |> pivot_longer(all_of(as.character(0:23)), names_to = "hour", values_to = "stops") |>
    mutate(hour = as.integer(hour), weekday = factor(stop_datetime, levels = rev(weekdays_order)))
  p <- ggplot(heatmap_long, aes(hour, weekday, fill = stops)) +
    geom_tile(colour = "white", linewidth = 0.35) +
    scale_fill_gradient(low = "#EEF3F5", high = teal, limits = c(0, NA), name = "Stops", labels = counts) +
    scale_x_continuous(breaks = hour_breaks, labels = hour_labels[hour_breaks + 1L], expand = expansion(mult = c(0, 0))) +
    scale_y_discrete(labels = function(x) substr(x, 1, 3), expand = expansion(mult = c(0, 0))) +
    labs(x = "Hour of day", y = NULL) + report_theme() +
    theme(panel.grid = element_blank(), legend.position = "right",
          legend.title = element_text(size = 13), legend.key.height = grid::unit(1.3, "cm"))
  plots$rq2_stops_heatmap <- save_report_plot(p, "rq2_stops_heatmap.svg", root, 4.8)

  # 7-11. Read the original collision CSV and source only side-effect-free helpers.
  # Expected vectors are the snapshot totals verified against the module analysis.
  collision_helpers <- new.env(parent = baseenv())
  sys.source(file.path(root, "collision/shared/collision_data_processing.R"), envir = collision_helpers)
  collision_raw <- read.csv(file.path(root, "collision/data/collision_data.csv"))
  collision_clean <- collision_helpers$clean_collision_data(collision_raw)
  stopifnot(nrow(collision_raw) == 16639L, nrow(collision_clean) == 15914L)
  weekday <- collision_helpers$count_weekday_collisions(collision_clean) |> arrange(Weekday)
  yearly <- collision_helpers$count_yearly_collisions(collision_clean) |> arrange(Year)
  month <- collision_helpers$count_monthly_collisions(collision_clean) |> arrange(Month)
  assert_close(weekday$Collisions, c(2230, 2474, 2465, 2393, 2620, 2072, 1660), "original collision weekday counts")
  assert_close(yearly$Year, 2011:2025, "collision year window")
  assert_close(yearly$Collisions, c(1216, 1203, 1169, 1223, 1292, 1396, 1423, 1273, 919, 587, 787, 894, 871, 877, 784), "original collision year counts")
  assert_close(month$Collisions, c(1227, 1218, 1304, 1302, 1313, 1222, 1293, 1359, 1481, 1500, 1393, 1302), "original collision month counts")
  all_dates <- seq(as.Date("2011-01-01"), as.Date("2025-12-31"), by = "day")
  days_per_month <- as.numeric(table(format(all_dates, "%m")))
  assert_close(days_per_month, c(465, 424, 465, 450, 465, 450, 465, 465, 450, 465, 450, 465), "collision calendar-day denominators")
  month$Daily_Average <- as.numeric(month$Collisions) / days_per_month[as.integer(month$Month)]
  assert_close(c(sum(weekday$Collisions), sum(yearly$Collisions), sum(month$Collisions)), rep(nrow(collision_clean), 3), "collision aggregation totals")

  p <- ggplot(weekday, aes(Weekday, Collisions)) +
    geom_col(fill = teal, width = 0.65) +
    geom_text(aes(label = counts(Collisions)), vjust = -0.6, size = 4.2) +
    scale_x_discrete(labels = function(x) substr(x, 1, 3)) +
    scale_y_continuous(labels = counts, limits = c(0, NA), expand = expansion(mult = c(0, 0.1))) +
    labs(x = "Day of week", y = "Collision records") + report_theme()
  plots$weekday_collisions <- save_report_plot(p, "weekday_collisions.svg", root)

  p <- ggplot(yearly, aes(Year, Collisions)) +
    geom_line(colour = teal, linewidth = 1.05) + geom_point(colour = teal, size = 2.6) +
    scale_x_continuous(breaks = 2011:2025, expand = expansion(mult = c(0.025, 0.025))) +
    scale_y_continuous(labels = counts, limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Year", y = "Collision records") + report_theme() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
  plots$yearly_collisions <- save_report_plot(p, "yearly_collisions.svg", root)

  p <- ggplot(month, aes(Month, Daily_Average)) +
    geom_col(fill = teal, width = 0.65) +
    geom_text(aes(label = sprintf("%.2f", Daily_Average)), vjust = -0.6, size = 3.9) +
    scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.1))) +
    labs(x = "Month", y = "Collision records per calendar day") + report_theme()
  plots$monthly_daily_average <- save_report_plot(p, "monthly_daily_average.svg", root)

  # 10. Use the same monthly counts before the calendar-day adjustment.
  p <- ggplot(month, aes(Month, Collisions)) +
    geom_col(fill = teal, width = 0.65) +
    geom_text(aes(label = counts(Collisions)), vjust = -0.6, size = 3.9) +
    scale_y_continuous(labels = counts, limits = c(0, NA), expand = expansion(mult = c(0, 0.1))) +
    labs(x = "Month", y = "Collision records") + report_theme()
  plots$monthly_collisions <- save_report_plot(p, "monthly_collisions.svg", root)

  # 11. Count records in the original year-month cells, retaining the full grid.
  # Inputs are occurrence dates after the original 2011-2025 cleaning rule;
  # output has 180 cells, with months left-to-right and years ascending upward.
  year_month <- as.data.frame(table(
    Year = factor(format(collision_clean$Date, "%Y"), levels = as.character(2011:2025)),
    Month = factor(format(collision_clean$Date, "%m"), levels = sprintf("%02d", 1:12))
  ), responseName = "Collisions") |>
    mutate(Year = as.integer(as.character(Year)),
           Month = factor(month.abb[as.integer(Month)], levels = month.abb))
  stopifnot(nrow(year_month) == 180L, !anyDuplicated(year_month[c("Year", "Month")]),
            identical(sort(unique(year_month$Year)), 2011:2025),
            identical(levels(year_month$Month), month.abb),
            all(year_month$Collisions >= 0L), !anyNA(year_month))
  heatmap_year_totals <- year_month |> group_by(Year) |>
    summarise(Collisions = sum(Collisions), .groups = "drop") |> arrange(Year)
  heatmap_month_totals <- year_month |> group_by(Month) |>
    summarise(Collisions = sum(Collisions), .groups = "drop") |> arrange(Month)
  assert_close(heatmap_year_totals$Collisions, yearly$Collisions, "collision heatmap yearly margins")
  assert_close(heatmap_month_totals$Collisions, month$Collisions, "collision heatmap monthly margins")
  assert_close(sum(year_month$Collisions), nrow(collision_clean), "collision heatmap total")

  p <- ggplot(year_month, aes(Month, Year, fill = Collisions)) +
    geom_tile(colour = "white", linewidth = 0.35) +
    scale_fill_gradient(low = "#EEF3F5", high = teal, limits = c(0, NA),
                        name = "Collision\nrecords", labels = counts) +
    scale_x_discrete(drop = FALSE, expand = expansion(mult = c(0, 0))) +
    scale_y_continuous(breaks = 2011:2025, expand = expansion(mult = c(0, 0))) +
    labs(x = "Month", y = "Year") + report_theme() +
    theme(panel.grid = element_blank(), legend.position = "right",
          legend.title = element_text(size = 13), legend.key.height = grid::unit(1.3, "cm"))
  plots$year_month_heatmap <- save_report_plot(p, "year_month_heatmap.svg", root, 6.2)

  message("Checks passed: Calls day/night totals = ", sum(types$day_n), "/", sum(types$night_n),
          "; Crime temporal/spatial cases = ", sum(monthly$n), "/", sum(combined$denominator_cases),
          "; Stops person/stop totals = ", sum(count_matrix), "/", sum(stop_matrix),
          "; Collisions = ", nrow(collision_clean), " across ", length(all_dates), " calendar days",
          "; collision heatmap = ", nrow(year_month), " cells with matching year/month margins.")
  invisible(plots)
}

report_plots <- prepare_report_figures()
