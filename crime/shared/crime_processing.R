# Reusable, deterministic processing for the Berkeley reported-case snapshot.
# These functions do not read files, change the working directory, or mutate
# their inputs. Callers retain the raw snapshot and record its provenance.

#' Require named columns before using an input table
#' @param data A data frame or tibble.
#' @param required Character vector of required column names.
#' @param label Character label used in an informative error.
#' @return Invisibly TRUE; otherwise raises an error.
.crime_require_columns <- function(data, required, label) {
  if (!is.data.frame(data)) stop(label, " must be a data frame", call. = FALSE)
  absent <- setdiff(required, names(data))
  if (length(absent)) {
    stop(label, " is missing columns: ", paste(absent, collapse = ", "), call. = FALSE)
  }
  invisible(TRUE)
}

#' Normalize whitespace while retaining genuinely missing text
#' @param x Atomic vector coercible to character.
#' @return Character vector, with trimmed/collapsed whitespace and empty
#'   strings represented by NA. ZIP codes are never inferred or geocoded.
.crime_text <- function(x) {
  value <- trimws(gsub("[[:space:]]+", " ", as.character(x)))
  value[!is.na(value) & value == ""] <- NA_character_
  value
}

#' Validate ISO calendar dates without a timezone conversion
#' @param dates Date vector or character vector of YYYY-MM-DD dates.
#' @param label Character label for errors.
#' @param allow_missing Logical: whether NA dates are permitted.
#' @return Date vector of the same length. Invalid or ambiguous dates error.
.crime_dates <- function(dates, label = "dates", allow_missing = TRUE) {
  if (inherits(dates, "Date")) {
    result <- dates
    invalid <- !is.na(dates) & !is.finite(as.numeric(dates))
  } else {
    if (!is.character(dates)) {
      stop(label, " must be Date or ISO date text", call. = FALSE)
    }
    value <- .crime_text(dates)
    format_ok <- is.na(value) | grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", value)
    result <- suppressWarnings(as.Date(value, format = "%Y-%m-%d"))
    invalid <- !is.na(value) & (!format_ok | is.na(result))
    invalid <- invalid | (!is.na(result) & format(result, "%Y-%m-%d") != value)
  }
  if (any(invalid, na.rm = TRUE) || (!allow_missing && anyNA(result))) {
    stop(label, " contains missing or invalid calendar dates", call. = FALSE)
  }
  result
}

#' Parse explicit mapping flags
#' @param x Logical vector or text containing TRUE/FALSE (case insensitive).
#' @param label Character label for errors.
#' @return Nonmissing logical vector. Other values are rejected, not guessed.
.crime_flags <- function(x, label) {
  text <- toupper(.crime_text(x))
  if (anyNA(text) || any(!text %in% c("TRUE", "FALSE"))) {
    stop(label, " must contain only TRUE or FALSE", call. = FALSE)
  }
  text == "TRUE"
}

#' Convert statute-level rows to one validated record per reported case
#'
#' Occurred Datetime is local, timezone-naive source text. Its calendar date
#' is retained; no UTC conversion is applied. Multiple statute rows may refer
#' to the same case. Their full local timestamp, type, ZIP, block and city
#' must agree after
#' whitespace normalization, including agreement on whether values are missing.
#' Unknown incident labels require an explicit mapping review. Excluded
#' categories and missing geographic fields remain available for audits.
#'
#' @param raw Data frame with Case Number, Occurred Datetime, Incident Type,
#'   ZIP Code, Block Address, and City; source columns are read as character.
#' @param mapping Data frame with incident_type, include_crime, crime_family,
#'   include_spatial, and spatial_group. Mapping flags are logical or TRUE/FALSE
#'   text. Each incident label must appear exactly once.
#' @return Tibble with case_id, occurred_date (Date), year/month (integer),
#'   month_start (Date), incident_type, crime_family, include_crime (logical),
#'   include_spatial (logical), spatial_group, zip, block_address, and city.
#'   There is exactly one row per case_id, in ascending case_id order.
prepare_cases <- function(raw, mapping) {
  .crime_require_columns(raw, c("Case Number", "Occurred Datetime", "Incident Type",
                               "ZIP Code", "Block Address", "City"), "raw")
  .crime_require_columns(mapping, c("incident_type", "include_crime", "crime_family",
                                   "include_spatial", "spatial_group"), "mapping")
  map <- tibble::tibble(
    incident_type = .crime_text(mapping$incident_type),
    include_crime = .crime_flags(mapping$include_crime, "mapping include_crime"),
    crime_family = .crime_text(mapping$crime_family),
    include_spatial = .crime_flags(mapping$include_spatial, "mapping include_spatial"),
    spatial_group = .crime_text(mapping$spatial_group)
  )
  if (anyNA(map$incident_type) || anyDuplicated(map$incident_type)) {
    stop("mapping incident_type must be nonmissing and unique", call. = FALSE)
  }
  if (any(map$include_crime & is.na(map$crime_family)) ||
      any(map$include_spatial & is.na(map$spatial_group))) {
    stop("included mapping categories require their family/group labels", call. = FALSE)
  }
  if (any(map$include_spatial & !map$include_crime)) {
    stop("include_spatial requires include_crime", call. = FALSE)
  }

  occurrence <- .crime_text(raw[["Occurred Datetime"]])
  # Accept date-only text or an ISO local timestamp, optionally with fractions.
  timestamp_pattern <- paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}",
                              "([ T]([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]",
                              "([.][0-9]+)?)?$")
  if (anyNA(occurrence) || any(!grepl(timestamp_pattern, occurrence))) {
    stop("Occurred Datetime contains missing or invalid local timestamps", call. = FALSE)
  }
  # ISO T and space separators express the same local timestamp. Retain the
  # full normalized text until case consistency is checked, so two times on
  # the same date cannot be silently merged merely because outputs use dates.
  occurrence <- sub("T", " ", occurrence, fixed = TRUE)
  date <- .crime_dates(substr(occurrence, 1L, 10L), "Occurred Datetime", FALSE)
  cases <- tibble::tibble(
    case_id = .crime_text(raw[["Case Number"]]),
    .occurred_local_timestamp = occurrence,
    occurred_date = date,
    incident_type = .crime_text(raw[["Incident Type"]]),
    zip = .crime_text(raw[["ZIP Code"]]),
    block_address = .crime_text(raw[["Block Address"]]),
    city = .crime_text(raw[["City"]])
  )
  if (anyNA(cases$case_id) || anyNA(cases$incident_type)) {
    stop("case_id and incident_type must be nonmissing", call. = FALSE)
  }
  case_versions <- dplyr::distinct(cases)
  conflicts <- case_versions |>
    dplyr::count(.data$case_id, name = "versions") |>
    dplyr::filter(.data$versions > 1L)
  if (nrow(conflicts)) {
    stop("conflicting case fields for ", nrow(conflicts),
         " case_id(s); review timestamp/type/ZIP/block/city before deduplicating", call. = FALSE)
  }
  unknown <- setdiff(unique(case_versions$incident_type), map$incident_type)
  if (length(unknown)) {
    stop("unknown incident_type labels require mapping review: ",
         paste(sort(unknown), collapse = "; "), call. = FALSE)
  }
  case_versions |>
    dplyr::left_join(map, by = "incident_type") |>
    dplyr::mutate(
      year = as.integer(format(.data$occurred_date, "%Y")),
      month = as.integer(format(.data$occurred_date, "%m")),
      month_start = as.Date(format(.data$occurred_date, "%Y-%m-01"))
    ) |>
    dplyr::select("case_id", "occurred_date", "year", "month",
                  "month_start", "incident_type", "crime_family",
                  "include_crime", "include_spatial", "spatial_group",
                  "zip", "block_address", "city") |>
    dplyr::arrange(.data$case_id)
}

#' Define the fixed calendar windows used for descriptive comparisons
#' @param scheme Character scalar: main (2016-2019, 2020-2021, 2022-2025)
#'   or equal (2018-2019, 2020-2021, 2022-2023).
#' @return Tibble of period (character), start/end (Date), months (integer),
#'   in chronological order. Windows are observation periods, not proof that
#'   police reporting is complete and not a causal pandemic intervention.
period_definitions <- function(scheme = "main") {
  if (length(scheme) != 1L || is.na(scheme) || !scheme %in% c("main", "equal")) {
    stop("scheme must be 'main' or 'equal'", call. = FALSE)
  }
  if (scheme == "main") {
    tibble::tibble(
      period = c("2016-2019", "2020-2021", "2022-2025"),
      start = as.Date(c("2016-01-01", "2020-01-01", "2022-01-01")),
      end = as.Date(c("2019-12-31", "2021-12-31", "2025-12-31")),
      months = c(48L, 24L, 48L)
    )
  } else {
    tibble::tibble(
      period = c("2018-2019", "2020-2021", "2022-2023"),
      start = as.Date(c("2018-01-01", "2020-01-01", "2022-01-01")),
      end = as.Date(c("2019-12-31", "2021-12-31", "2023-12-31")),
      months = rep(24L, 3L)
    )
  }
}

#' Assign dates to the explicitly defined observation windows
#' @param dates Date vector or ISO date text; NA values remain NA.
#' @param scheme Character scalar, main or equal; see period_definitions().
#' @return Character vector of period labels; dates outside the selected
#'   windows (including all of 2026) are NA. Both endpoints are inclusive.
assign_period <- function(dates, scheme = "main") {
  date <- .crime_dates(dates)
  definitions <- period_definitions(scheme)
  output <- rep(NA_character_, length(date))
  for (i in seq_len(nrow(definitions))) {
    keep <- !is.na(date) & date >= definitions$start[i] & date <= definitions$end[i]
    output[keep] <- definitions$period[i]
  }
  output
}

#' Validate the case-level input required by aggregation functions
#' @param cases Case-level data frame returned by prepare_cases().
#' @param extra Character vector of additional required columns.
#' @return Date vector of validated occurrence dates. Duplicate IDs error
#'   to prevent accidentally counting statute rows as cases.
.crime_check_cases <- function(cases, extra = character()) {
  .crime_require_columns(cases, c("case_id", "occurred_date", extra), "cases")
  ids <- .crime_text(cases$case_id)
  if (anyNA(ids) || anyDuplicated(ids)) {
    stop("cases must contain nonmissing unique case_id values", call. = FALSE)
  }
  .crime_dates(cases$occurred_date, "cases occurred_date", FALSE)
}

#' Count cases on a complete calendar-month by category grid
#'
#' A month with no input cases is treated as unknown coverage and raises an
#' error. A category with no cases in an otherwise represented month receives
#' zero. Callers must first audit the all-case table before filtering crimes;
#' a represented month is still not evidence of fully complete reporting.
#'
#' @param cases Case-level data frame; may be prefiltered by include_crime.
#' @param start,end Date or ISO text defining inclusive full calendar months.
#' @param group_col Character scalar naming the category column.
#' @return Tibble with month_start (Date), category (character), n (integer),
#'   ordered by month and category. Category universe is all labels in input.
monthly_counts <- function(cases, start = as.Date("2016-01-01"),
                           end = as.Date("2025-12-31"), group_col = "crime_family") {
  if (length(group_col) != 1L || is.na(group_col)) stop("group_col must be one column", call. = FALSE)
  date <- .crime_check_cases(cases, group_col)
  start <- .crime_dates(start, "start", FALSE)
  end <- .crime_dates(end, "end", FALSE)
  if (length(start) != 1L || length(end) != 1L || start > end) {
    stop("start and end must define an ordered single date range", call. = FALSE)
  }
  if (format(start, "%d") != "01" || format(end + 1, "%d") != "01") {
    stop("monthly_counts requires complete calendar-month boundaries", call. = FALSE)
  }
  category <- .crime_text(cases[[group_col]])
  if (anyNA(category)) stop("category labels must be nonmissing", call. = FALSE)
  all_months <- seq(start, as.Date(format(end, "%Y-%m-01")), by = "month")
  in_window <- date >= start & date <= end
  observed_months <- as.Date(format(date[in_window], "%Y-%m-01"))
  missing_months <- all_months[!all_months %in% observed_months]
  if (length(missing_months)) {
    stop("unknown coverage: no input cases in calendar month(s): ",
         paste(format(missing_months, "%Y-%m"), collapse = ", "), call. = FALSE)
  }
  observed <- tibble::tibble(month_start = observed_months, category = category[in_window]) |>
    dplyr::count(.data$month_start, .data$category, name = "n")
  tidyr::expand_grid(month_start = all_months, category = sort(unique(category))) |>
    dplyr::left_join(observed, by = c("month_start", "category")) |>
    dplyr::mutate(n = dplyr::coalesce(.data$n, 0L)) |>
    dplyr::arrange(.data$month_start, .data$category)
}

#' Summarize included cases using fixed calendar exposure and a common denominator
#' @param cases Case-level data frame already filtered to the intended included
#'   population, usually include_crime. No hidden inclusion filter is applied.
#' @param scheme Character scalar, main or equal.
#' @param group_col Character scalar naming a nonmissing category column.
#' @return Tibble: period, category, n, months, monthly_mean, share. Category
#'   cells are completed across all periods. share is a fraction (0-1), not a
#'   percent, and is NA when a period has no cases. With no input categories,
#'   returns an empty tibble with these typed columns. Rows are chronological
#'   by period, then alphabetical by category.
period_summary <- function(cases, scheme = "main", group_col = "crime_family") {
  if (length(group_col) != 1L || is.na(group_col)) stop("group_col must be one column", call. = FALSE)
  date <- .crime_check_cases(cases, group_col)
  category <- .crime_text(cases[[group_col]])
  if (anyNA(category)) stop("category labels must be nonmissing", call. = FALSE)
  definitions <- period_definitions(scheme)
  observed <- tibble::tibble(period = assign_period(date, scheme), category = category) |>
    dplyr::filter(!is.na(.data$period)) |>
    dplyr::count(.data$period, .data$category, name = "n")
  tidyr::expand_grid(period = definitions$period, category = sort(unique(category))) |>
    dplyr::left_join(observed, by = c("period", "category")) |>
    dplyr::left_join(dplyr::select(definitions, "period", "months"), by = "period") |>
    dplyr::mutate(n = dplyr::coalesce(.data$n, 0L), monthly_mean = .data$n / .data$months) |>
    dplyr::group_by(.data$period) |>
    dplyr::mutate(share = if (sum(.data$n) > 0) .data$n / sum(.data$n) else NA_real_) |>
    dplyr::ungroup() |>
    dplyr::select("period", "category", "n", "months", "monthly_mean", "share")
}

#' Summarize spatial cases over an explicit fixed ZIP candidate set
#'
#' Rows with missing or unlisted ZIP labels are excluded here; callers must
#' report them in a separate audit. Labels are not treated as exact municipal
#' boundaries. Rank is deterministic: descending case count, then ascending
#' ZIP label; tied counts therefore receive different ranks in ZIP order.
#'
#' @param cases Case-level data frame already filtered to include_spatial.
#' @param scheme Character scalar, main or equal.
#' @param eligible_zips Nonempty character vector of distinct ZIP labels.
#' @return Tibble with period, zip, n, months, monthly_mean, share, rank.
#'   Every candidate ZIP appears in every period, even with zero cases. share
#'   is its fraction of cases in the selected ZIP set, not all city cases;
#'   it is NA when that selected-period denominator is zero. Periods are
#'   chronological, with rows inside each period in rank order.
zip_summary <- function(cases, scheme = "main", eligible_zips) {
  date <- .crime_check_cases(cases, "zip")
  if (!is.character(eligible_zips)) stop("eligible_zips must be character", call. = FALSE)
  candidates <- .crime_text(eligible_zips)
  if (!length(candidates) || anyNA(candidates) || anyDuplicated(candidates)) {
    stop("eligible_zips must be a nonempty set of distinct labels", call. = FALSE)
  }
  candidates <- sort(candidates)
  definitions <- period_definitions(scheme)
  observed <- tibble::tibble(period = assign_period(date, scheme), zip = .crime_text(cases$zip)) |>
    dplyr::filter(!is.na(.data$period), .data$zip %in% candidates) |>
    dplyr::count(.data$period, .data$zip, name = "n")
  tidyr::expand_grid(period = definitions$period, zip = candidates) |>
    dplyr::left_join(observed, by = c("period", "zip")) |>
    dplyr::left_join(dplyr::select(definitions, "period", "months"), by = "period") |>
    dplyr::mutate(n = dplyr::coalesce(.data$n, 0L), monthly_mean = .data$n / .data$months,
                  .period_order = match(.data$period, definitions$period)) |>
    dplyr::arrange(.data$.period_order, dplyr::desc(.data$n), .data$zip) |>
    dplyr::group_by(.data$period) |>
    dplyr::mutate(share = if (sum(.data$n) > 0) .data$n / sum(.data$n) else NA_real_,
                  rank = dplyr::row_number()) |>
    dplyr::ungroup() |>
    dplyr::select("period", "zip", "n", "months", "monthly_mean", "share", "rank")
}

#' Track a fixed baseline set of top-k ZIP labels through later periods
#'
#' The first period appearing in the ordered input is the baseline. Top-k
#' selection is made once using descending baseline count and ascending ZIP
#' label to break ties. Subsequent ranks cannot change membership. The complete
#' ZIP candidate set must be present in every period. A baseline with no cases
#' errors because its arbitrary zero-count ranking is not a meaningful hotspot.
#'
#' @param zip_table Tibble produced by zip_summary().
#' @param k Positive integer no larger than the candidate ZIP count.
#' @return All input period-by-ZIP rows in their original order, with columns
#'   period, zip, n, monthly_mean, share, rank, baseline_hotspot (logical).
#'   For tied positive and zero counts, the same stated ZIP tie rule applies.
track_baseline_hotspots <- function(zip_table, k = 3) {
  required <- c("period", "zip", "n", "monthly_mean", "share", "rank")
  .crime_require_columns(zip_table, required, "zip_table")
  if (length(k) != 1L || is.na(k) || !is.numeric(k) || !is.finite(k) || k < 1 || k != floor(k)) {
    stop("k must be a positive integer", call. = FALSE)
  }
  if (!nrow(zip_table)) stop("cannot select baseline hotspots from an empty table", call. = FALSE)
  if (anyNA(zip_table$period) || anyNA(zip_table$zip) ||
      anyNA(zip_table$n) || any(zip_table$n < 0) || any(!is.finite(zip_table$n))) {
    stop("zip_table requires nonmissing keys and finite nonnegative counts", call. = FALSE)
  }
  if (anyDuplicated(zip_table[c("period", "zip")])) {
    stop("zip_table has duplicate period/ZIP rows", call. = FALSE)
  }
  periods <- unique(zip_table$period)
  baseline <- zip_table[zip_table$period == periods[1], , drop = FALSE]
  if (k > nrow(baseline)) stop("k exceeds the eligible ZIP count", call. = FALSE)
  same_candidates <- vapply(periods, function(period) {
    setequal(zip_table$zip[zip_table$period == period], baseline$zip)
  }, logical(1))
  if (!all(same_candidates)) stop("each period must have the same ZIP candidates", call. = FALSE)
  if (sum(baseline$n) == 0) stop("baseline period has no cases; hotspots are undefined", call. = FALSE)
  baseline <- baseline[order(-baseline$n, baseline$zip), , drop = FALSE]
  selected <- baseline$zip[seq_len(k)]
  zip_table |>
    dplyr::select(dplyr::all_of(required)) |>
    dplyr::mutate(baseline_hotspot = .data$zip %in% selected)
}
