# Small synthetic cases isolate counting rules without downloading any data.
example_mapping <- function() {
  tibble::tibble(
    incident_type = c("Burglary Auto", "Theft", "Documentation"),
    include_crime = c("TRUE", "TRUE", "FALSE"),
    crime_family = c("Vehicle property", "Other property", "Excluded"),
    include_spatial = c("TRUE", "TRUE", "FALSE"),
    spatial_group = c("Vehicle break-ins", "Other theft", NA_character_),
    rationale = c("Included category", "Included category", "Not a confirmed offense")
  )
}

example_raw <- function() {
  tibble::tibble(
    `Case Number` = c("a", "a", "b", "c"),
    `Occurred Datetime` = c("2019-12-31 23:30:00", "2019-12-31 23:30:00",
                            "2020-01-01 00:30:00", "2026-02-01 15:00:00"),
    `Incident Type` = c("Burglary Auto", "Burglary Auto", "Theft", "Documentation"),
    `Statute` = c("S1", "S2", "S3", "S4"),
    `ZIP Code` = c("94704", "94704", "94703", NA_character_),
    `Block Address` = c("100 SAMPLE ST", "100 SAMPLE ST", "200 EXAMPLE ST", ""),
    `City` = rep("BERKELEY", 4)
  )
}

count_cases <- function(dates, categories = rep("A", length(dates)),
                        zips = rep("94704", length(dates))) {
  tibble::tibble(case_id = paste0("case", seq_along(dates)),
                 occurred_date = as.Date(dates), crime_family = categories, zip = zips)
}
