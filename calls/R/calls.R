# Functions for cleaning and summarising the BPD Calls for Service data.
# The notebooks in calls/analysis/ load them with source(here::here("R", "calls.R")).
# here() finds calls/.here, so all paths are relative to calls/.

library(dplyr)
library(tidyr)
library(stringr)
library(lubridate)
library(readr)

PACIFIC <- "America/Los_Angeles"
BERKELEY <- c(lat = 37.8715, lon = -122.2730)

PUBLIC_SOURCES <- c(
  "Telephone", "911 Call", "OnLine", "Cellular",
  "Voice over Internet Protocol", "CHP Transfer", "CHP", "Alarm"
)
OFFICER_SOURCES <- c("Officer Initiated", "On View", "Traffic Stop")
OTHER_TYPES <- "All other types"


#' Convert ArcGIS timestamps to Berkeley local time
#'
#' @param epoch_ms Numeric or character vector: milliseconds since
#'   1970-01-01 UTC.
#' @return POSIXct vector in America/Los_Angeles. Missing values stay missing.
to_pacific <- function(epoch_ms) {
  as_datetime(as.numeric(epoch_ms) / 1000, tz = PACIFIC)
}


#' Split a call type such as "CFS 415E - Noise Disturbance" into code and label
#'
#' @param call_type Character vector of raw `Call_Type` values.
#' @return Tibble with two character columns, `call_code` ("415E") and
#'   `call_label` ("Noise Disturbance"). Values without " - " are used as both.
split_call_type <- function(call_type) {
  text <- str_trim(call_type)
  parts <- str_match(text, "^(?:CFS )?(.+?) - (.+)$")
  tibble(
    call_code = coalesce(parts[, 2], text),
    call_label = coalesce(parts[, 3], text)
  )
}


#' Group the raw `Source` column by who started the call
#'
#' @param source Character vector, for example "Telephone" or "On View".
#' @return Character vector: "Public", "Officer" or "Unknown" (missing or
#'   "Other").
classify_source <- function(source) {
  case_when(
    source %in% PUBLIC_SOURCES ~ "Public",
    source %in% OFFICER_SOURCES ~ "Officer",
    .default = "Unknown"
  )
}


#' Make the analysis table from the raw download
#'
#' Converts the time to Berkeley time, drops rows with no time, keeps the
#' local calendar days from `first_date` to `last_date` (both included) and
#' adds readable call type and source columns.
#'
#' @param raw Data frame with the raw columns `Incident_Number`,
#'   `CreateDatetime`, `Call_Type`, `Source` and `Priority`.
#' @param first_date,last_date Date or "YYYY-MM-DD" character.
#' @return Tibble with one row per call, sorted by time: `incident`,
#'   `created_utc` (POSIXct), `date` (Date), `hour` (integer 0-23),
#'   `call_code`, `call_label`, `source`, `source_group`, `priority`
#'   (character).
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
    filter(!is.na(created_utc), between(date, as.Date(first_date), as.Date(last_date))) |>
    arrange(created_utc, incident)
}


#' Read the clean table written by calls_01_clean.qmd
#'
#' @param path Character: path to `calls_clean.csv.gz`.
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


#' Find the days that are 23 or 25 hours long because the clocks change
#'
#' @param first_date,last_date Date or "YYYY-MM-DD": range of days to
#'   check (both included).
#' @param tz Character: time zone name.
#' @return Date vector.
dst_transition_dates <- function(first_date, last_date, tz = PACIFIC) {
  days <- seq(as.Date(first_date), as.Date(last_date) + 1, by = "day")
  midnights <- as.POSIXct(format(days), tz = tz)
  hours_long <- as.numeric(diff(midnights), units = "hours")
  days[-length(days)][hours_long != 24]
}


#' Count calls for every day and hour, with zeros for hours without calls
#'
#' The zeros matter: leaving them out would make quiet hours look busier.
#'
#' @param calls Data frame with `date` (Date) and `hour` (integer) columns.
#' @param first_date,last_date Date or "YYYY-MM-DD": first and last day
#'   (both included).
#' @return Tibble with `date` (Date), `hour` (integer 0-23) and `n`
#'   (integer count).
hourly_counts <- function(calls, first_date, last_date) {
  all_days <- seq(as.Date(first_date), as.Date(last_date), by = "day")
  calls |>
    filter(date %in% all_days) |>
    count(date, hour, name = "n") |>
    complete(date = all_days, hour = 0:23, fill = list(n = 0L)) |>
    arrange(date, hour)
}


#' Percentile interval for each row of a matrix of bootstrap estimates
#'
#' @param boot Numeric matrix: one row per estimate, one column per resample.
#' @param level Numeric between 0 and 1: confidence level.
#' @return Numeric matrix with one row per estimate and two columns: lower
#'   and upper limit.
row_intervals <- function(boot, level) {
  edge <- (1 - level) / 2
  unname(t(apply(boot, 1, quantile, probs = c(edge, 1 - edge), names = FALSE)))
}


#' Mean calls per hour of day, with a bootstrap confidence interval
#'
#' Whole days are resampled, because calls on the same day are related.
#'
#' @param counts Tibble from `hourly_counts()`.
#' @param n_boot Integer: number of resamples.
#' @param level Numeric between 0 and 1: confidence level.
#' @param seed Integer: random seed, so the result can be reproduced.
#' @return Tibble with `hour` (integer) and numeric `mean`, `low`, `high`.
bootstrap_hourly_ci <- function(counts, n_boot = 2000, level = 0.95, seed = 159) {
  # One row per day, so that a resample draws whole days.
  day_by_hour <- counts |>
    arrange(date, hour) |>
    pivot_wider(names_from = hour, values_from = n) |>
    select(-date) |>
    as.matrix()

  set.seed(seed)
  boot <- replicate(n_boot, {
    days <- sample(nrow(day_by_hour), replace = TRUE)
    colMeans(day_by_hour[days, , drop = FALSE])
  })
  ci <- row_intervals(boot, level)

  tibble(
    hour = as.integer(colnames(day_by_hour)),
    mean = unname(colMeans(day_by_hour)),
    low = ci[, 1],
    high = ci[, 2]
  )
}


#' Label hours of the day as "Day" or "Night"
#'
#' @param hour Integer vector: hour of day, 0-23.
#' @param day_start Integer: first hour of the day.
#' @param day_end Integer: first hour of the night.
#' @return Character vector: "Day" when `day_start <= hour < day_end`, otherwise "Night".
label_period <- function(hour, day_start = 6, day_end = 18) {
  if (!(0 <= day_start && day_start < day_end && day_end <= 24)) {
    stop("need 0 <= day_start < day_end <= 24")
  }
  if_else(hour >= day_start & hour < day_end, "Day", "Night")
}


#' Label calls as "Day" or "Night" using sunrise and sunset in Berkeley
#'
#' @param created_utc POSIXct vector: time of each call.
#' @return Character vector: "Day" between sunrise and sunset on the local calendar day,
#'   otherwise "Night". Missing times give NA.
label_sun_period <- function(created_utc) {
  local_date <- as_date(with_tz(created_utc, PACIFIC))
  known <- unique(local_date[!is.na(local_date)])
  if (length(known) == 0) {
    return(rep(NA_character_, length(created_utc)))
  }
  # Ask for local times. With tz = "UTC", suncalc gives the previous
  # evening's sunset and almost every call would be labelled "Night".
  sun <- suncalc::getSunlightTimes(
    date = known, lat = BERKELEY[["lat"]], lon = BERKELEY[["lon"]],
    keep = c("sunrise", "sunset"), tz = PACIFIC
  )
  row <- match(local_date, sun$date)
  if_else(created_utc >= sun$sunrise[row] & created_utc < sun$sunset[row], "Day", "Night")
}


#' Keep the listed call types and put every other type into one group
#'
#' @param call_label Character vector of call types.
#' @param top_types Character vector: types to keep.
#' @return Factor with levels `top_types` followed by "All other types".
lump_types <- function(call_label, top_types) {
  factor(
    if_else(call_label %in% top_types, call_label, OTHER_TYPES),
    levels = c(top_types, OTHER_TYPES)
  )
}


#' Share of each call type in the day and at night
#'
#' @param calls Data frame with character columns `call_label` and
#'   `period` ("Day" or "Night").
#' @param top_types Character vector: types to report; the rest become
#'   "All other types".
#' @return Tibble with `call_label`, counts `day_n` and `night_n`, and
#'   numeric `day_pct`, `night_pct` (each sums to 100) and `diff_pp` (night
#'   minus day, in percentage points).
type_shares <- function(calls, top_types) {
  calls |>
    mutate(
      call_label = lump_types(call_label, top_types),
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


#' Bootstrap confidence intervals for `diff_pp` from `type_shares()`
#'
#' Whole days are resampled, because one event can lead to several calls.
#'
#' @inheritParams type_shares
#' @inheritParams bootstrap_hourly_ci
#' @param calls Data frame with `date` (Date), `call_label` and `period`.
#' @return Tibble with `call_label` and numeric `diff_pp`, `low`, `high`.
share_diff_ci <- function(calls, top_types, n_boot = 2000, level = 0.95, seed = 159) {
  type <- lump_types(calls$call_label, top_types)
  day_id <- factor(as.character(calls$date))
  is_day <- calls$period == "Day"
  # One row per calendar day, one column per call type.
  day_counts <- unclass(table(day_id[is_day], type[is_day]))
  night_counts <- unclass(table(day_id[!is_day], type[!is_day]))

  diff_for_days <- function(days) {
    day <- colSums(day_counts[days, , drop = FALSE])
    night <- colSums(night_counts[days, , drop = FALSE])
    100 * (night / sum(night) - day / sum(day))
  }

  set.seed(seed)
  boot <- replicate(n_boot, diff_for_days(sample(nrow(day_counts), replace = TRUE)))
  ci <- row_intervals(boot, level)

  tibble(
    call_label = levels(type),
    diff_pp = unname(diff_for_days(seq_len(nrow(day_counts)))),
    low = ci[, 1],
    high = ci[, 2]
  )
}


#' Cramer's V: strength of the link between two categories, from 0 to 1
#'
#' Unlike a p-value, it does not grow just because the sample is large.
#'
#' @param counts Numeric matrix or data frame of counts.
#' @return Numeric, a single value between 0 and 1.
cramers_v <- function(counts) {
  observed <- as.matrix(counts)
  total <- sum(observed)
  expected <- outer(rowSums(observed), colSums(observed)) / total
  chi_square <- sum((observed - expected)^2 / expected)
  sqrt(chi_square / (total * (min(dim(observed)) - 1)))
}


#' Write hours 0-23 as clock labels such as "12 am" and "3 pm"
#'
#' @param hour Integer vector: hour of day, 0-23.
#' @return Character vector.
hour_label <- function(hour) {
  stopifnot("hours must be between 0 and 23" = all(hour %in% 0:23))
  clock <- if_else(hour %% 12 == 0, 12, hour %% 12)
  paste(clock, if_else(hour < 12, "am", "pm"))
}
