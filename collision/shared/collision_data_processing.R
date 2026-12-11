# Functions for processing collision data

#' Clean collision data
#'
#' Convert dates to Date format and keep records from 2011 to 2025.
#'
#' @param data A data frame containing a Date column.
#' @return A cleaned data frame.
clean_collision_data <- function(data) {

  data$Date <- as.Date(data$Date, format = "%Y-%m-%d")

data_clean <- data[
  !is.na(data$Date) &
  data$Date >= as.Date("2011-01-01") &
  data$Date <= as.Date("2025-12-31"),
  , drop = FALSE
]

  return(data_clean)
}


#' Count collisions by weekday
#'
#' Calculate weekdays and count collisions for each day.
#'
#' @param data A data frame with a Date column in Date format.
#' @return A data frame with weekdays and collision counts.
count_weekday_collisions <- function(data) {

  # weekdays() uses LC_TIME. Use the portable C locale for the English
  # plot labels, then restore the caller's locale even if counting fails.
  original_locale <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", original_locale), add = TRUE)
  Sys.setlocale("LC_TIME", "C")
  weekday <- weekdays(data$Date)

  counts <- as.data.frame(table(weekday))

  names(counts) <- c("Weekday", "Collisions")

  counts$Weekday <- factor(
    counts$Weekday,
    levels = c("Monday", "Tuesday", "Wednesday",
               "Thursday", "Friday", "Saturday", "Sunday")
  )

  return(counts)
}


#' Count collisions by year
#'
#' Calculate the total number of collisions in each year.
#'
#' @param data A data frame with a Date column in Date format.
#' @return A data frame containing years and collision counts.

count_yearly_collisions <- function(data) {

  year <- format(data$Date, "%Y")

  counts <- as.data.frame(table(year))

  names(counts) <- c("Year", "Collisions")

  counts$Year <- as.integer(as.character(counts$Year))

  return(counts)
}

#' Count collisions by month
#'
#' Calculate the total number of collisions in each month.
#'
#' @param data A data frame with a Date column in Date format.
#' @return A data frame containing months and collision counts.

count_monthly_collisions <- function(data) {

  month <- factor(
    format(data$Date, "%m"),
    levels = sprintf("%02d", 1:12),
    labels = month.abb
  )

  counts <- as.data.frame(table(month))

  names(counts) <- c("Month", "Collisions")

  return(counts)
}