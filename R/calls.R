# Functions for cleaning and summarising BPD Calls for Service data.
#
# Load them in a notebook with:  source(here::here("R", "calls.R"))

library(dplyr)
library(tidyr)
library(stringr)
library(lubridate)
library(readr)

PACIFIC <- "America/Los_Angeles"

# Sources that mean a police officer started the call, not a member of the public.
OFFICER_SOURCES <- c("Officer Initiated", "On View", "Traffic Stop")
# Sources that mean the call came from outside the department.
PUBLIC_SOURCES <- c(
  "Telephone", "911 Call", "OnLine", "Cellular",
  "Voice over Internet Protocol", "CHP Transfer", "CHP", "Alarm"
)

OTHER_TYPES <- "All other types"

# Berkeley, used to compute sunrise and sunset.
BERKELEY_LAT <- 37.8715
BERKELEY_LON <- -122.2730


#' Convert ArcGIS timestamps to Berkeley local time.
#'
#' The Transparency Hub stores `CreateDatetime` as milliseconds since
#' 1970-01-01 in UTC. Berkeley is 7 or 8 hours behind UTC, so the raw numbers
#' must be converted before looking at the hour of day.
#'
#' @param epoch_ms Numeric or character vector: milliseconds since
#'   1970-01-01 00:00 UTC. Missing values are allowed.
#' @return POSIXct vector in the "America/Los_Angeles" time zone. Missing
#'   inputs stay missing (NA).
to_pacific <- function(epoch_ms) {
  seconds <- as.numeric(epoch_ms) / 1000
  utc <- as.POSIXct(seconds, origin = "1970-01-01", tz = "UTC")
  with_tz(utc, PACIFIC)
}


#' Split a raw call type such as "CFS 415E - Noise Disturbance".
#'
#' @param call_type Character vector of raw `Call_Type` values.
#' @return Tibble with one row per input value and two character columns:
#'   `call_code` ("415E") and `call_label` ("Noise Disturbance"). Values
#'   without the " - " separator (for example "A4TECH") are used as both
#'   code and label.
split_call_type <- function(call_type) {
  text <- str_trim(call_type)
  parts <- str_match(text, "^(?:CFS )?(.+?) - (.+)$")
  tibble(
    call_code = coalesce(parts[, 2], text),
    call_label = coalesce(parts[, 3], text)
  )
}


#' Group the raw `Source` column into who started the call.
#'
#' @param source Character vector of raw `Source` values, for example
#'   "Telephone" or "911 Call".
#' @return Character vector: "Public" (phone, 911, online and similar),
#'   "Officer" (an officer started the call) or "Unknown" (missing or
#'   "Other").
classify_source <- function(source) {
  case_when(
    source %in% PUBLIC_SOURCES ~ "Public",
    source %in% OFFICER_SOURCES ~ "Officer",
    .default = "Unknown"
  )
}


#' Turn the raw Calls for Service table into the table used in the analysis.
#'
#' Steps: convert the timestamp to Berkeley time, drop rows with no
#' timestamp, keep only calls between two dates (so that every day in the
#' data is a complete day), and add readable call type and source columns.
#'
#' @param raw Data frame with at least the columns `Incident_Number`,
#'   `CreateDatetime`, `Call_Type`, `Source` and `Priority`.
#' @param first_date,last_date First and last local calendar day to keep
#'   (both included), as Date or "YYYY-MM-DD" text.
#' @return Tibble with one row per call and the columns `incident`,
#'   `created_utc` (POSIXct, UTC), `date` (Date, Berkeley time), `hour`
#'   (integer 0-23, Berkeley time), `call_code`, `call_label`, `source`,
#'   `source_group` and `priority`, sorted by time.
clean_calls <- function(raw, first_date, last_date) {
  local <- to_pacific(raw$CreateDatetime)
  types <- split_call_type(raw$Call_Type)
  tibble(
    incident = raw$Incident_Number,
    created_utc = with_tz(local, "UTC"),
    date = as_date(local),
    hour = as.integer(hour(local)),
    call_code = types$call_code,
    call_label = types$call_label,
    source = raw$Source,
    source_group = classify_source(raw$Source),
    priority = raw$Priority
  ) |>
    filter(
      !is.na(created_utc),
      date >= as.Date(first_date),
      date <= as.Date(last_date)
    ) |>
    arrange(created_utc, incident)
}


#' Save the cleaned table as a compressed CSV file.
#'
#' @param clean Tibble made by `clean_calls()`.
#' @param path File name ending in ".csv.gz".
#' @return The input table, invisibly.
save_clean_calls <- function(clean, path) {
  write_csv(clean, path)
}


#' Read the table saved by `save_clean_calls()`.
#'
#' @param path File written by `save_clean_calls()`.
#' @return Tibble with the same columns and types as `clean_calls()`.
load_clean_calls <- function(path) {
  read_csv(
    path,
    col_types = cols(
      incident = col_character(),
      created_utc = col_datetime(),
      date = col_date(),
      hour = col_integer(),
      .default = col_character()
    )
  )
}


#' Find the days that are not 24 hours long because the clocks change.
#'
#' @param first_date,last_date Range of calendar days to check (both
#'   included), as Date or "YYYY-MM-DD" text.
#' @param tz Time zone name.
#' @return Date vector: the days in the range that have 23 or 25 hours.
dst_transition_dates <- function(first_date, last_date, tz = PACIFIC) {
  days <- seq(as.Date(first_date), as.Date(last_date) + 1, by = "day")
  midnights <- as.POSIXct(format(days), tz = tz)
  hours_long <- as.numeric(diff(midnights), units = "hours")
  days[-length(days)][hours_long != 24]
}


#' Count calls for every day and every hour of the day.
#'
#' Hours with no calls are kept as zeros. Without them the average for quiet
#' hours (for example 4 am) would be too high.
#'
#' @param calls Cleaned calls with `date` and `hour` columns.
#' @param first_date,last_date First and last day of the table (both
#'   included).
#' @return Tibble with one row per day and hour: `date`, `hour` (0-23) and
#'   `n` (number of calls, 0 if there were none).
hourly_counts <- function(calls, first_date, last_date) {
  all_days <- seq(as.Date(first_date), as.Date(last_date), by = "day")
  calls |>
    filter(date %in% all_days) |>
    count(date, hour, name = "n") |>
    complete(date = all_days, hour = 0:23, fill = list(n = 0L)) |>
    arrange(date, hour)
}


#' Average calls per hour of day, with a bootstrap confidence interval.
#'
#' Whole days are resampled together (with replacement). This keeps the link
#' between calls made on the same day.
#'
#' @param counts Tibble made by `hourly_counts()`: `date`, `hour`, `n`.
#' @param n_boot Number of bootstrap resamples.
#' @param level Confidence level, between 0 and 1.
#' @param seed Seed for the random number generator, so the result can be
#'   reproduced.
#' @return Tibble with one row per hour: `hour`, `mean`, `low` and `high`.
bootstrap_hourly_ci <- function(counts, n_boot = 2000, level = 0.95, seed = 159) {
  wide <- counts |>
    arrange(date, hour) |>
    pivot_wider(names_from = hour, values_from = n)
  day_by_hour <- as.matrix(wide[, -1])
  n_days <- nrow(day_by_hour)

  set.seed(seed)
  boot_means <- replicate(n_boot, {
    picked_days <- sample(n_days, replace = TRUE)
    colMeans(day_by_hour[picked_days, , drop = FALSE])
  })
  boot_means <- matrix(boot_means, nrow = ncol(day_by_hour))

  tail <- (1 - level) / 2
  tibble(
    hour = as.integer(colnames(day_by_hour)),
    mean = unname(colMeans(day_by_hour)),
    low = apply(boot_means, 1, quantile, probs = tail, names = FALSE),
    high = apply(boot_means, 1, quantile, probs = 1 - tail, names = FALSE)
  )
}


#' Label each hour of the day as "Day" or "Night".
#'
#' @param hour Integer vector, hour of day 0 to 23.
#' @param day_start First hour that counts as day (included).
#' @param day_end First hour that counts as night again (not part of the day).
#' @return Character vector: "Day" when `day_start <= hour < day_end`,
#'   otherwise "Night".
label_period <- function(hour, day_start = 6, day_end = 18) {
  if (!(0 <= day_start && day_start < day_end && day_end <= 24)) {
    stop("need 0 <= day_start < day_end <= 24")
  }
  if_else(hour >= day_start & hour < day_end, "Day", "Night")
}


#' Label each call as "Day" or "Night" using sunrise and sunset.
#'
#' @param created_utc POSIXct vector: time of each call.
#' @param lat,lon Latitude and longitude of the place. Default: Berkeley.
#' @param tz Local time zone of the place, used to find the calendar day.
#' @return Character vector: "Day" if the call was made between sunrise and
#'   sunset on its local calendar day, otherwise "Night". Missing times give
#'   NA.
label_sun_period <- function(created_utc, lat = BERKELEY_LAT, lon = BERKELEY_LON, tz = PACIFIC) {
  local_date <- as_date(with_tz(created_utc, tz))
  if (all(is.na(local_date))) {
    return(rep(NA_character_, length(created_utc)))
  }
  # Ask for local time: with tz = "UTC" the evening sunset falls on the next
  # UTC date and suncalc returns the previous evening's sunset instead.
  sun <- suncalc::getSunlightTimes(
    date = unique(local_date[!is.na(local_date)]), lat = lat, lon = lon,
    keep = c("sunrise", "sunset"), tz = tz
  )
  row <- match(local_date, sun$date)
  is_day <- created_utc >= sun$sunrise[row] & created_utc < sun$sunset[row]
  if_else(is_day, "Day", "Night")
}


#' Share of each call type within the day and within the night.
#'
#' @param calls Cleaned calls with a `call_label` column and a `period`
#'   column ("Day" or "Night").
#' @param top_types Character vector of call types to report. All other
#'   types are added together as "All other types".
#' @return Tibble with one row per type in `top_types` plus "All other
#'   types": `call_label`, `day_n` and `night_n` (number of calls), `day_pct`
#'   and `night_pct` (percent of all calls in that period; each column sums
#'   to 100) and `diff_pp` (night minus day, in percentage points).
type_shares <- function(calls, top_types) {
  calls |>
    mutate(
      call_label = if_else(call_label %in% top_types, call_label, OTHER_TYPES),
      call_label = factor(call_label, levels = c(top_types, OTHER_TYPES)),
      period = factor(period, levels = c("Day", "Night"))
    ) |>
    count(call_label, period, .drop = FALSE) |>
    pivot_wider(names_from = period, values_from = n) |>
    transmute(
      call_label = as.character(call_label),
      day_n = Day,
      night_n = Night,
      day_pct = 100 * Day / sum(Day),
      night_pct = 100 * Night / sum(Night),
      diff_pp = night_pct - day_pct
    )
}


#' Bootstrap confidence intervals for the night-minus-day share differences.
#'
#' Whole calendar days are resampled, because calls on the same day are
#' related (one event can produce several calls).
#'
#' @param calls Cleaned calls with `date`, `call_label` and `period` columns.
#' @param top_types Call types to report; the rest become "All other types".
#' @param n_boot Number of bootstrap resamples.
#' @param level Confidence level, between 0 and 1.
#' @param seed Seed for the random number generator.
#' @return Tibble with the same rows as `type_shares()`: `call_label`,
#'   `diff_pp`, `low` and `high`.
share_diff_ci <- function(calls, top_types, n_boot = 2000, level = 0.95, seed = 159) {
  type_levels <- c(top_types, OTHER_TYPES)
  label <- if_else(calls$call_label %in% top_types, calls$call_label, OTHER_TYPES)
  label <- factor(label, levels = type_levels)
  day_id <- factor(as.character(calls$date))
  is_day <- calls$period == "Day"

  # One row per calendar day, one column per call type.
  day_counts <- unclass(table(day_id[is_day], label[is_day]))
  night_counts <- unclass(table(day_id[!is_day], label[!is_day]))

  difference <- function(day_total, night_total) {
    100 * (night_total / sum(night_total) - day_total / sum(day_total))
  }

  n_days <- nrow(day_counts)
  set.seed(seed)
  boot <- replicate(n_boot, {
    picked_days <- sample(n_days, replace = TRUE)
    difference(
      colSums(day_counts[picked_days, , drop = FALSE]),
      colSums(night_counts[picked_days, , drop = FALSE])
    )
  })

  tail <- (1 - level) / 2
  tibble(
    call_label = type_levels,
    diff_pp = unname(difference(colSums(day_counts), colSums(night_counts))),
    low = apply(boot, 1, quantile, probs = tail, names = FALSE),
    high = apply(boot, 1, quantile, probs = 1 - tail, names = FALSE)
  )
}


#' Cramer's V, a 0-to-1 measure of how strongly two categories are linked.
#'
#' 0 means the row and column categories are unrelated; 1 means one fully
#' determines the other. Unlike a p-value it does not grow just because the
#' sample is large.
#'
#' @param counts Matrix or data frame of counts (rows by columns).
#' @return A single number, Cramer's V.
cramers_v <- function(counts) {
  observed <- as.matrix(counts)
  total <- sum(observed)
  expected <- outer(rowSums(observed), colSums(observed)) / total
  chi_square <- sum((observed - expected)^2 / expected)
  smaller_side <- min(dim(observed)) - 1
  sqrt(chi_square / (total * smaller_side))
}


#' Turn hours 0-23 into clock labels such as "12 am" and "3 pm".
#'
#' @param hour Integer vector, hours of the day 0 to 23.
#' @return Character vector with one label per hour.
hour_label <- function(hour) {
  if (any(hour < 0 | hour > 23)) {
    stop("hours must be between 0 and 23")
  }
  clock <- if_else(hour %% 12 == 0, 12, hour %% 12)
  paste(clock, if_else(hour < 12, "am", "pm"))
}
