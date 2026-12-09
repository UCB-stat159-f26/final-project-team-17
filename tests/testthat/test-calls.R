# Tests for the functions in R/calls.R, R/download.R and R/plotting.R.

# Milliseconds since 1970 for a UTC time written as text.
ms <- function(text) {
  as.numeric(as.POSIXct(text, tz = "UTC")) * 1000
}

make_raw <- function() {
  tibble(
    Incident_Number = c("a", "b", "c", "d"),
    CreateDatetime = c(
      ms("2025-01-15 20:30"), # Jan 15, 12:30 local
      NA,                     # no timestamp
      ms("2025-01-16 07:59"), # Jan 15, 23:59 local
      ms("2025-01-16 08:00")  # Jan 16, 00:00 local
    ),
    Call_Type = "CFS 484 - Theft",
    Source = c("Telephone", "Telephone", "Officer Initiated", "911 Call"),
    Priority = "Level 4"
  )
}

test_that("to_pacific is 8 hours behind UTC in winter", {
  local <- to_pacific(ms("2025-01-15 20:30"))
  expect_equal(hour(local), 12)
  expect_equal(minute(local), 30)
})

test_that("to_pacific is 7 hours behind UTC in summer", {
  expect_equal(hour(to_pacific(ms("2025-07-15 20:30"))), 13)
})

test_that("to_pacific can move a call to the previous day", {
  local <- to_pacific(ms("2025-01-15 03:00"))
  expect_equal(as_date(local), as.Date("2025-01-14"))
  expect_equal(hour(local), 19)
})

test_that("to_pacific keeps missing values and accepts text", {
  local <- to_pacific(c(NA, "1736973000000"))
  expect_true(is.na(local[1]))
  expect_equal(hour(local[2]), 12)
})

test_that("split_call_type splits a regular value", {
  parts <- split_call_type("CFS 415E - Noise Disturbance")
  expect_equal(parts$call_code, "415E")
  expect_equal(parts$call_label, "Noise Disturbance")
})

test_that("split_call_type handles a code with a space", {
  parts <- split_call_type("CFS 273 5 - Domestic Violence")
  expect_equal(parts$call_code, "273 5")
  expect_equal(parts$call_label, "Domestic Violence")
})

test_that("split_call_type handles values without CFS or without a separator", {
  parts <- split_call_type(c("A4TECH", "VREL - Vehicle Release"))
  expect_equal(parts$call_code, c("A4TECH", "VREL"))
  expect_equal(parts$call_label, c("A4TECH", "Vehicle Release"))
})

test_that("classify_source groups the sources", {
  source <- c("Telephone", "911 Call", "CHP", "Officer Initiated", "On View", "Other", NA)
  expect_equal(
    classify_source(source),
    c("Public", "Public", "Public", "Officer", "Officer", "Unknown", "Unknown")
  )
})

test_that("clean_calls drops missing times and days outside the range", {
  clean <- clean_calls(make_raw(), "2025-01-15", "2025-01-15")
  expect_equal(clean$incident, c("a", "c"))
  expect_equal(clean$hour, c(12L, 23L))
  expect_equal(clean$date, as.Date(c("2025-01-15", "2025-01-15")))
  expect_equal(clean$call_label, c("Theft", "Theft"))
  expect_equal(clean$source_group, c("Public", "Officer"))
})

test_that("clean_calls keeps both end days", {
  clean <- clean_calls(make_raw(), "2025-01-15", "2025-01-16")
  expect_equal(clean$incident, c("a", "c", "d"))
})

test_that("load_clean_calls reads back the saved table with the right types", {
  clean <- clean_calls(make_raw(), "2025-01-15", "2025-01-16")
  path <- file.path(withr::local_tempdir(), "clean.csv.gz")
  write_csv(clean, path)
  loaded <- load_clean_calls(path)
  expect_equal(loaded$incident, clean$incident)
  expect_equal(loaded$date, clean$date)
  expect_equal(loaded$hour, clean$hour)
  expect_equal(as.numeric(loaded$created_utc), as.numeric(clean$created_utc))
})

test_that("dst_transition_dates finds the two clock changes in 2025", {
  expect_equal(
    dst_transition_dates("2025-01-01", "2025-12-31"),
    as.Date(c("2025-03-09", "2025-11-02"))
  )
})

test_that("dst_transition_dates finds nothing in June", {
  expect_length(dst_transition_dates("2025-06-01", "2025-06-30"), 0)
})

test_that("hourly_counts keeps empty hours and empty days", {
  calls <- tibble(
    date = as.Date(c("2025-01-01", "2025-01-01", "2025-01-03")),
    hour = c(5L, 5L, 23L)
  )
  counts <- hourly_counts(calls, "2025-01-01", "2025-01-03")
  expect_equal(nrow(counts), 3 * 24)
  expect_equal(counts$n[counts$date == as.Date("2025-01-01") & counts$hour == 5], 2)
  expect_equal(counts$n[counts$date == as.Date("2025-01-03") & counts$hour == 23], 1)
  expect_equal(sum(counts$n[counts$date == as.Date("2025-01-02")]), 0)
  expect_equal(sum(counts$n), 3)
})

test_that("hourly_counts ignores calls outside the date range", {
  calls <- tibble(date = as.Date(c("2025-01-01", "2025-02-01")), hour = c(1L, 1L))
  counts <- hourly_counts(calls, "2025-01-01", "2025-01-02")
  expect_equal(nrow(counts), 2 * 24)
  expect_equal(sum(counts$n), 1)
})

make_counts <- function() {
  set.seed(1)
  days <- seq(as.Date("2025-01-01"), by = "day", length.out = 400)
  expand_grid(date = days, hour = 0:23) |>
    mutate(n = rpois(n(), lambda = if_else(hour < 6, 2, 10)))
}

test_that("bootstrap_hourly_ci brackets the mean and is reproducible", {
  counts <- make_counts()
  first <- bootstrap_hourly_ci(counts, n_boot = 500, seed = 1)
  again <- bootstrap_hourly_ci(counts, n_boot = 500, seed = 1)
  expect_equal(first, again)
  expect_equal(first$hour, 0:23)

  by_hand <- counts |> group_by(hour) |> summarise(mean = mean(n), se = sd(n) / sqrt(n()))
  expect_equal(first$mean, by_hand$mean)
  expect_true(all(first$low < first$mean & first$mean < first$high))
  # The interval should be close to mean +/- 1.96 standard errors.
  expect_equal(first$high - first$low, 2 * 1.96 * by_hand$se, tolerance = 0.2)
})

test_that("bootstrap_hourly_ci gives a zero-width interval for constant data", {
  counts <- expand_grid(date = seq(as.Date("2025-01-01"), by = "day", length.out = 30), hour = 0:23) |>
    mutate(n = 3)
  out <- bootstrap_hourly_ci(counts, n_boot = 100)
  expect_equal(out$low, rep(3, 24))
  expect_equal(out$high, rep(3, 24))
})

test_that("bootstrap_hourly_ci works with a single resample", {
  out <- bootstrap_hourly_ci(make_counts(), n_boot = 1)
  expect_equal(nrow(out), 24)
  expect_true(all(out$low == out$high))
})

test_that("label_period uses 6 am and 6 pm by default", {
  expect_equal(
    label_period(c(0, 5, 6, 12, 17, 18, 23)),
    c("Night", "Night", "Day", "Day", "Day", "Night", "Night")
  )
})

test_that("label_period accepts other boundaries and rejects bad ones", {
  expect_equal(label_period(c(6, 7, 19, 20), 7, 20), c("Night", "Day", "Day", "Night"))
  expect_error(label_period(c(1, 2), 18, 6))
})

test_that("label_sun_period follows the seasons in Berkeley", {
  times <- as.POSIXct(
    c(
      "2025-06-21 19:00", # 12:00 local, light
      "2025-06-22 03:00", # 20:00 local, still light in June
      "2025-06-21 11:00", # 04:00 local, dark
      "2025-12-21 20:00", # 12:00 local, light
      "2025-12-22 02:00", # 18:00 local, dark in December
      "2025-12-21 14:30"  # 06:30 local, dark in December
    ),
    tz = "UTC"
  )
  expect_equal(label_sun_period(times), c("Day", "Day", "Night", "Day", "Night", "Night"))
})

test_that("label_sun_period returns NA for missing times", {
  times <- as.POSIXct(c("2025-06-21 19:00", NA), tz = "UTC")
  expect_equal(label_sun_period(times), c("Day", NA))
  expect_equal(label_sun_period(as.POSIXct(NA, tz = "UTC")), NA_character_)
})

test_that("label_sun_period is right just before and after sunset", {
  # Sunset in Berkeley on 2025-06-21 is at about 8:35 pm local = 03:35 UTC.
  times <- as.POSIXct(c("2025-06-22 03:25", "2025-06-22 03:45"), tz = "UTC")
  expect_equal(label_sun_period(times), c("Day", "Night"))
})

test_that("clean_calls gives hour 1 to both 1 am hours on the day clocks go back", {
  raw <- make_raw()
  # 2025-11-02: 1:30 am PDT is 08:30 UTC, 1:30 am PST is 09:30 UTC.
  raw$CreateDatetime <- c(ms("2025-11-02 08:30"), NA, ms("2025-11-02 09:30"), ms("2025-11-02 10:30"))
  clean <- clean_calls(raw, "2025-11-02", "2025-11-02")
  expect_equal(clean$hour, c(1L, 1L, 2L))
})

test_that("type_shares matches a small example worked out by hand", {
  calls <- tibble(
    call_label = c("A", "A", "B", "C", "A", "B", "B", "B"),
    period = c("Day", "Day", "Day", "Day", "Night", "Night", "Night", "Night")
  )
  shares <- type_shares(calls, c("A", "B"))
  expect_equal(shares$call_label, c("A", "B", "All other types"))
  expect_equal(shares$day_n, c(2, 1, 1))
  expect_equal(shares$night_n, c(1, 3, 0))
  expect_equal(shares$day_pct, c(50, 25, 25))
  expect_equal(shares$night_pct, c(25, 75, 0))
  expect_equal(shares$diff_pp, c(-25, 50, -25))
})

test_that("lump_types keeps the listed types and groups the rest last", {
  lumped <- lump_types(c("B", "A", "C", "D"), c("A", "B"))
  expect_equal(as.character(lumped), c("B", "A", "All other types", "All other types"))
  expect_equal(levels(lumped), c("A", "B", "All other types"))
})

make_two_period_calls <- function() {
  set.seed(3)
  n <- 4000
  days <- seq(as.Date("2025-01-01"), by = "day", length.out = 40)
  calls <- tibble(
    date = sample(days, n, replace = TRUE),
    call_label = sample(c("A", "B", "C"), n, replace = TRUE, prob = c(0.5, 0.3, 0.2)),
    period = sample(c("Day", "Night"), n, replace = TRUE)
  )
  # Make type A more common at night.
  flip <- calls$call_label == "A" & runif(n) < 0.4
  calls$period[flip] <- "Night"
  calls
}

test_that("share_diff_ci agrees with type_shares and brackets the estimate", {
  calls <- make_two_period_calls()
  shares <- type_shares(calls, c("A", "B"))
  ci <- share_diff_ci(calls, c("A", "B"), n_boot = 500, seed = 2)
  expect_equal(ci$call_label, shares$call_label)
  expect_equal(ci$diff_pp, shares$diff_pp)
  expect_true(all(ci$low < ci$diff_pp & ci$diff_pp < ci$high))
  # Type A was made more common at night, so its whole interval is above 0.
  expect_gt(ci$low[ci$call_label == "A"], 0)
})

test_that("share_diff_ci is reproducible", {
  calls <- make_two_period_calls()
  one <- share_diff_ci(calls, c("A", "B"), n_boot = 200, seed = 5)
  two <- share_diff_ci(calls, c("A", "B"), n_boot = 200, seed = 5)
  expect_equal(one, two)
})

test_that("cramers_v is 0 for unrelated and 1 for fully linked categories", {
  expect_equal(cramers_v(matrix(c(10, 20, 10, 20), nrow = 2)), 0)
  expect_equal(cramers_v(matrix(c(30, 0, 0, 30), nrow = 2)), 1)
})

test_that("cramers_v matches a hand calculation and chisq.test", {
  counts <- matrix(c(30, 20, 20, 30), nrow = 2)
  # chi-square = 100 * (30*30 - 20*20)^2 / (50*50*50*50) = 4, so V = sqrt(4/100).
  expect_equal(cramers_v(counts), 0.2)
  chi_square <- unname(chisq.test(counts, correct = FALSE)$statistic)
  expect_equal(cramers_v(counts), sqrt(chi_square / 100))
})

test_that("hour_label writes clock labels", {
  expect_equal(
    hour_label(c(0, 1, 11, 12, 13, 23)),
    c("12 am", "1 am", "11 am", "12 pm", "1 pm", "11 pm")
  )
  expect_error(hour_label(24))
})

test_that("fetch_feature_layer follows pages until the server is done", {
  pages <- list(
    list(features = list(attributes = data.frame(ObjectId = 1:2)), exceededTransferLimit = TRUE),
    list(features = list(attributes = data.frame(ObjectId = 3L)))
  )
  asked <- character()
  fake_read <- function(url) {
    asked <<- c(asked, url)
    pages[[length(asked)]]
  }
  out <- fetch_feature_layer("http://example.test/query", page_size = 2, read_json = fake_read)
  expect_equal(out$ObjectId, 1:3)
  expect_match(asked[1], "resultOffset=0&")
  expect_match(asked[2], "resultOffset=2&")
})

test_that("fetch_feature_layer stops at an empty page", {
  pages <- list(
    list(features = list(attributes = data.frame(ObjectId = 1:2)), exceededTransferLimit = TRUE),
    list(features = list())
  )
  asked <- 0
  fake_read <- function(url) {
    asked <<- asked + 1
    pages[[asked]]
  }
  out <- fetch_feature_layer("http://example.test/query", page_size = 2, read_json = fake_read)
  expect_equal(out$ObjectId, 1:2)
  expect_equal(asked, 2)
})

test_that("fetch_feature_layer stops when the server returns an error", {
  fake_read <- function(url) list(error = list(code = 400, message = "bad request"))
  expect_error(fetch_feature_layer("http://example.test/query", read_json = fake_read), "bad request")
})

test_that("fetch_feature_layer tries again when a request fails", {
  calls_made <- 0
  flaky_read <- function(url) {
    calls_made <<- calls_made + 1
    if (calls_made == 1) stop("timeout")
    list(features = list(attributes = data.frame(ObjectId = 1:2)))
  }
  out <- fetch_feature_layer("http://example.test/query", read_json = flaky_read)
  expect_equal(out$ObjectId, 1:2)
  expect_equal(calls_made, 2)
})

test_that("fetch_feature_layer gives up after the allowed number of tries", {
  always_fails <- function(url) stop("timeout")
  expect_error(
    fetch_feature_layer("http://example.test/query", read_json = always_fails, tries = 2),
    "no answer after 2 tries"
  )
})
