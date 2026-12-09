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