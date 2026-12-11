testthat::test_that("multiple statutes do not inflate case counts and exclusions are retained", {
  cases <- prepare_cases(example_raw(), example_mapping())
  testthat::expect_equal(nrow(cases), 3L)
  testthat::expect_equal(cases$case_id, c("a", "b", "c"))
  testthat::expect_identical(cases$occurred_date[1], as.Date("2019-12-31"))
  testthat::expect_identical(cases$year, c(2019L, 2020L, 2026L))
  testthat::expect_false(cases$include_crime[3])
  testthat::expect_true(is.na(cases$zip[3]))
  testthat::expect_true(is.na(cases$block_address[3]))
  included <- cases[cases$include_crime, ]
  summary <- period_summary(included)
  testthat::expect_equal(sum(summary$n), 2L)
  testthat::expect_equal(prepare_cases(rbind(example_raw(), example_raw()[1, ]),
                                     example_mapping()), cases)
})

testthat::test_that("whitespace is normalized before checking consistent case fields", {
  raw <- example_raw()
  raw$`Case Number`[2] <- "  a  "
  raw$`Incident Type`[2] <- " Burglary   Auto "
  raw$`Block Address`[2] <- " 100\t SAMPLE   ST "
  raw$`ZIP Code`[2] <- " 94704 "
  raw$City[2] <- " BERKELEY "
  raw$`Occurred Datetime`[2] <- "2019-12-31T23:30:00"
  testthat::expect_equal(nrow(prepare_cases(raw, example_mapping())), 3L)
})

testthat::test_that("conflicts in each case-level field cannot be silently discarded", {
  replacements <- list(`Occurred Datetime` = "2020-01-01 23:30:00",
                       `Incident Type` = "Theft", `ZIP Code` = "94703",
                       `Block Address` = "300 DIFFERENT ST", City = "OTHER CITY")
  for (field in names(replacements)) {
    raw <- example_raw()
    raw[[field]][2] <- replacements[[field]]
    testthat::expect_error(prepare_cases(raw, example_mapping()), "conflicting case fields")
  }
  raw <- example_raw()
  raw$`Block Address`[2] <- NA_character_
  testthat::expect_error(prepare_cases(raw, example_mapping()), "conflicting case fields")
  raw <- example_raw()
  raw$`Occurred Datetime`[2] <- "2019-12-31 23:31:00"
  testthat::expect_error(prepare_cases(raw, example_mapping()), "conflicting case fields.*timestamp")
})

testthat::test_that("unknown labels and ambiguous mappings require explicit review", {
  raw <- example_raw()
  raw$`Incident Type`[3] <- "New source category"
  testthat::expect_error(prepare_cases(raw, example_mapping()), "unknown incident_type")
  map <- rbind(example_mapping(), example_mapping()[1, ])
  testthat::expect_error(prepare_cases(example_raw(), map), "nonmissing and unique")
  map <- example_mapping()
  map$include_crime[1] <- "maybe"
  testthat::expect_error(prepare_cases(example_raw(), map), "TRUE or FALSE")
  map <- example_mapping()
  map$crime_family[1] <- ""
  testthat::expect_error(prepare_cases(example_raw(), map), "family/group")
})

testthat::test_that("missing identifiers, types, invalid dates and bad times fail", {
  for (field in c("Case Number", "Incident Type", "Occurred Datetime")) {
    raw <- example_raw()
    raw[[field]][3] <- " "
    testthat::expect_error(prepare_cases(raw, example_mapping()), "missing|nonmissing")
  }
  for (bad in c("2020-02-30 12:00:00", "2020-01-01 25:00:00", "01/02/2020",
                "2020-01-01 12:00:00 UTC", "not a date")) {
    raw <- example_raw()
    raw$`Occurred Datetime`[3] <- bad
    testthat::expect_error(prepare_cases(raw, example_mapping()), "invalid")
  }
})

testthat::test_that("main period endpoints are inclusive and 2026 remains outside", {
  dates <- as.Date(c("2015-12-31", "2016-01-01", "2019-12-31", "2020-01-01",
                     "2021-12-31", "2022-01-01", "2025-12-31", "2026-01-01", NA))
  testthat::expect_identical(assign_period(dates),
    c(NA_character_, "2016-2019", "2016-2019", "2020-2021", "2020-2021",
      "2022-2025", "2022-2025", NA_character_, NA_character_))
  testthat::expect_identical(period_definitions()$months, c(48L, 24L, 48L))
  testthat::expect_error(assign_period("2020-02-30"), "invalid")
  testthat::expect_error(period_definitions("unplanned"), "scheme")
})

testthat::test_that("equal windows have exactly 24 months and exclude unselected years", {
  testthat::expect_identical(assign_period(c("2017-12-31", "2018-01-01", "2019-12-31",
    "2020-01-01", "2021-12-31", "2022-01-01", "2023-12-31", "2024-01-01"), "equal"),
    c(NA_character_, "2018-2019", "2018-2019", "2020-2021", "2020-2021",
      "2022-2023", "2022-2023", NA_character_))
  testthat::expect_identical(period_definitions("equal")$months, rep(24L, 3L))
})

testthat::test_that("monthly grid distinguishes zero categories from unobserved months", {
  cases <- count_cases(c("2020-01-01", "2020-01-31", "2020-02-29"), c("A", "A", "B"))
  counts <- monthly_counts(cases, as.Date("2020-01-01"), as.Date("2020-02-29"))
  testthat::expect_equal(nrow(counts), 4L)
  testthat::expect_identical(counts$n, c(2L, 0L, 0L, 1L))
  testthat::expect_equal(sum(counts$n), nrow(cases))
  testthat::expect_error(monthly_counts(cases, "2020-01-01", "2020-03-31"),
                         "unknown coverage.*2020-03")
  testthat::expect_error(monthly_counts(cases, "2020-01-02", "2020-02-29"), "complete calendar")
  testthat::expect_error(monthly_counts(cases[0, ], "2020-01-01", "2020-01-31"), "unknown coverage")
})

testthat::test_that("aggregators reject duplicated case IDs instead of counting statutes", {
  cases <- count_cases(c("2020-01-01", "2020-01-02"))
  cases$case_id[2] <- cases$case_id[1]
  testthat::expect_error(monthly_counts(cases, "2020-01-01", "2020-01-31"), "unique case_id")
  testthat::expect_error(period_summary(cases), "unique case_id")
  testthat::expect_error(zip_summary(cases, eligible_zips = "94704"), "unique case_id")
})

testthat::test_that("period totals, exposure and shares use the same included population", {
  cases <- count_cases(c("2016-01-01", "2019-12-31", "2020-01-01", "2020-01-02",
                         "2021-12-31", "2022-01-01", "2026-01-01"),
                       c("A", "B", "A", "A", "B", "B", "A"))
  out <- period_summary(cases)
  testthat::expect_equal(nrow(out), 6L)
  testthat::expect_identical(out$n, c(1L, 1L, 2L, 1L, 0L, 1L))
  testthat::expect_equal(out$monthly_mean, out$n / c(48, 48, 24, 24, 48, 48))
  testthat::expect_equal(out$share, c(1/2, 1/2, 2/3, 1/3, 0, 1))
  testthat::expect_equal(sum(out$n), 6L)
  testthat::expect_equal(as.numeric(tapply(out$share, out$period, sum)), c(1, 1, 1))
  testthat::expect_equal(period_summary(cases, "equal")$months, rep(24L, 6))
})

testthat::test_that("period empty denominators are explicit and empty inputs retain schema", {
  out <- period_summary(count_cases("2020-02-01"))
  testthat::expect_true(all(is.na(out$share[out$n == 0L])))
  testthat::expect_equal(out$share[out$n > 0L], 1)
  empty <- period_summary(count_cases(character()))
  testthat::expect_equal(nrow(empty), 0L)
  testthat::expect_named(empty, c("period", "category", "n", "months", "monthly_mean", "share"))
})

testthat::test_that("ZIP grid uses an explicit denominator and deterministic tie ranks", {
  cases <- count_cases(c("2018-01-01", "2018-01-02", "2018-01-03", "2018-01-04",
                         "2020-01-01", "2020-01-02", "2026-01-01"),
                       zips = c("94704", "94703", "99999", NA, "94704", "94704", "94703"))
  out <- zip_summary(cases, eligible_zips = c("94705", "94704", "94703"))
  testthat::expect_equal(nrow(out), 9L)
  baseline <- out[out$period == "2016-2019", ]
  testthat::expect_identical(baseline$zip, c("94703", "94704", "94705"))
  testthat::expect_identical(baseline$rank, 1:3)
  testthat::expect_equal(baseline$share, c(.5, .5, 0))
  testthat::expect_equal(sum(out$n), 4L)
  testthat::expect_true(all(is.na(out$share[out$period == "2022-2025"])))
  testthat::expect_error(zip_summary(cases, eligible_zips = c("94704", "94704")), "distinct")
  testthat::expect_error(zip_summary(cases, eligible_zips = character()), "nonempty")
})

testthat::test_that("baseline hotspot membership remains fixed when later rankings reverse", {
  cases <- count_cases(c("2018-01-01", "2018-01-02", "2020-01-01", "2020-01-02"),
                       zips = c("94703", "94704", "94704", "94704"))
  table <- zip_summary(cases, eligible_zips = c("94704", "94703"))
  tracked <- track_baseline_hotspots(table, k = 1)
  testthat::expect_named(tracked, c("period", "zip", "n", "monthly_mean", "share", "rank", "baseline_hotspot"))
  testthat::expect_equal(nrow(tracked), nrow(table))
  testthat::expect_true(all(tracked$baseline_hotspot == (tracked$zip == "94703")))
  testthat::expect_equal(tracked$rank[tracked$period == "2020-2021" & tracked$zip == "94703"], 2L)
  testthat::expect_error(track_baseline_hotspots(table, k = 3), "eligible ZIP count")
  testthat::expect_error(track_baseline_hotspots(table, k = 0), "positive integer")
  testthat::expect_error(track_baseline_hotspots(table, k = 1.5), "positive integer")
})

testthat::test_that("empty spatial results do not manufacture baseline hotspots", {
  cases <- count_cases(character())
  table <- zip_summary(cases, eligible_zips = c("94703", "94704"))
  testthat::expect_equal(nrow(table), 6L)
  testthat::expect_true(all(table$n == 0L))
  testthat::expect_true(all(is.na(table$share)))
  testthat::expect_error(track_baseline_hotspots(table, k = 1), "baseline period has no cases")
  testthat::expect_error(track_baseline_hotspots(table[0, ], k = 1), "empty table")
})

testthat::test_that("hotspot tracking rejects changing candidate sets or duplicated rows", {
  cases <- count_cases("2018-01-01")
  table <- zip_summary(cases, eligible_zips = c("94703", "94704"))
  testthat::expect_error(track_baseline_hotspots(table[-3, ], k = 1), "same ZIP candidates")
  testthat::expect_error(track_baseline_hotspots(rbind(table, table[1, ]), k = 1), "duplicate")
})
