# Tests for collision data processing functions

# Load functions
source("shared/collision_data_processing.R")

# Create a small test dataset
test_data <- data.frame(
  Date = c("2010-05-01", "2015-06-10",
           "2022-09-15", NA, "2026-01-01")
)

# Run the cleaning function
cleaned <- clean_collision_data(test_data)

# Test 1: Check number of remaining rows
stopifnot(nrow(cleaned) == 2)

# Test 2: Check date format
stopifnot(inherits(cleaned$Date, "Date"))

# Test 3: Check that only valid years remain
stopifnot(all(cleaned$Date >= as.Date("2011-01-01") &
              cleaned$Date <= as.Date("2025-12-31")))

print("All cleaning function tests passed!")


# Test the weekday counting function

# Create a small dataset with known weekdays
weekday_test <- data.frame(
  Date = as.Date(c(
    "2025-01-06",  # Monday
    "2025-01-07",  # Tuesday
    "2025-01-08",  # Wednesday
    "2025-01-06"   # Monday
  ))
)

# Run the function
weekday_result <- count_weekday_collisions(weekday_test)

# Check the expected counts
stopifnot(
  weekday_result$Collisions[
    weekday_result$Weekday == "Monday"
  ] == 2
)

stopifnot(
  weekday_result$Collisions[
    weekday_result$Weekday == "Tuesday"
  ] == 1
)

stopifnot(
  weekday_result$Collisions[
    weekday_result$Weekday == "Wednesday"
  ] == 1
)

print("All weekday counting tests passed!")

# Test the yearly counting function

# Create a small dataset with known years
yearly_test <- data.frame(
  Date = as.Date(c(
    "2022-01-01",  # 2022
    "2022-06-15",  # 2022
    "2023-03-10",  # 2023
    "2024-02-29"   # 2024
  ))
)

# Run the function
yearly_result <- count_yearly_collisions(yearly_test)

# Check the expected counts
stopifnot(
  yearly_result$Collisions[
    yearly_result$Year == 2022
  ] == 2
)

stopifnot(
  yearly_result$Collisions[
    yearly_result$Year == 2023
  ] == 1
)

stopifnot(
  yearly_result$Collisions[
    yearly_result$Year == 2024
  ] == 1
)

print("All yearly counting tests passed!")

# Test the monthly counting function

# Create a small dataset with known months
monthly_test <- data.frame(
  Date = as.Date(c(
    "2022-01-01",  # January
    "2023-01-15",  # January
    "2024-02-29",  # February
    "2025-03-10"   # March
  ))
)

# Run the function
monthly_result <- count_monthly_collisions(monthly_test)

# Check the expected counts
stopifnot(
  monthly_result$Collisions[
    monthly_result$Month == "Jan"
  ] == 2
)

stopifnot(
  monthly_result$Collisions[
    monthly_result$Month == "Feb"
  ] == 1
)

stopifnot(
  monthly_result$Collisions[
    monthly_result$Month == "Mar"
  ] == 1
)

stopifnot(
  monthly_result$Collisions[
    monthly_result$Month == "Apr"
  ] == 0
)

print("All monthly counting tests passed!")