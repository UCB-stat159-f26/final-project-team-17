# RQ2: Traffic collision patterns by month and year

# Read the collision dataset
collision <- read.csv("collision_data.csv")

# Convert Date to date format
collision$Date <- as.Date(collision$Date, format = "%Y-%m-%d")

# Remove records with missing dates
collision_clean <- collision[!is.na(collision$Date), ]

# Extract year from Date
collision_clean$Year <- as.integer(format(collision_clean$Date, "%Y"))

# Count collisions by year
yearly_counts <- as.data.frame(table(collision_clean$Year))

# Rename columns
names(yearly_counts) <- c("Year", "Collisions")

# Display results
print(yearly_counts)

# Keep years from 2011 to 2025
yearly_counts$Year <- as.integer(
  as.character(yearly_counts$Year)
)

yearly_counts <- yearly_counts[
  yearly_counts$Year >= 2011 &
  yearly_counts$Year <= 2025, ]

# Display filtered results
print(yearly_counts)

# Plot yearly collision trends

library(ggplot2)

p2 <- ggplot(yearly_counts,
             aes(x = Year, y = Collisions)) +
  geom_line(color = "steelblue", linewidth = 1) +
  geom_point(color = "steelblue", size = 2) +
  scale_x_continuous(breaks = 2011:2025) +
  labs(
    title = "Annual Traffic Collisions in Berkeley (2011-2025)",
    x = "Year",
    y = "Number of Collisions"
  ) +
  theme_minimal()

# Save the figure
ggsave(
  "yearly_collisions.png",
  plot = p2,
  width = 10,
  height = 5
)

# Check monthly collision counts by year
collision_clean$Month <- as.integer(
  format(collision_clean$Date, "%m")
)

monthly_check <- table(
  collision_clean$Year,
  collision_clean$Month
)

print(monthly_check[as.character(2011:2025), ])

# Monthly collision patterns (2011-2025)

# Keep records from 2011 to 2025
collision_monthly <- collision_clean[
  collision_clean$Year >= 2011 &
  collision_clean$Year <= 2025, ]

# Count collisions by month
monthly_counts <- as.data.frame(
  table(collision_monthly$Month)
)

# Rename columns
names(monthly_counts) <- c("Month", "Collisions")

# Convert month numbers to month names
monthly_counts$Month <- factor(
  month.abb[as.integer(as.character(monthly_counts$Month))],
  levels = month.abb
)

# Display monthly counts
print(monthly_counts)

# Plot monthly collision counts

p3 <- ggplot(
  monthly_counts,
  aes(x = Month, y = Collisions)
) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Monthly Traffic Collisions in Berkeley (2011-2025)",
    x = "Month",
    y = "Number of Collisions"
  ) +
  theme_minimal()

# Save the monthly chart
ggsave(
  "monthly_collisions.png",
  plot = p3,
  width = 9,
  height = 5
)

# Calculate average daily collisions by month

# Number of calendar days in each month from 2011 to 2025
days_per_month <- c(
  465, 424, 465, 450, 465, 450,
  465, 465, 450, 465, 450, 465
)

# Calculate average collisions per day
monthly_counts$Daily_Average <- monthly_counts$Collisions /
  days_per_month

# Display results
print(monthly_counts)

# Plot average daily collisions by month

p4 <- ggplot(
  monthly_counts,
  aes(x = Month, y = Daily_Average)
) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Average Daily Traffic Collisions by Month in Berkeley",
    subtitle = "Based on collision records from 2011 to 2025",
    x = "Month",
    y = "Average Collisions per Day"
  ) +
  theme_minimal()

# Save the figure
ggsave(
  "monthly_daily_average.png",
  plot = p4,
  width = 9,
  height = 5
)

# Create a data frame for year-month heatmap
year_month_df <- as.data.frame(table(
  collision_monthly$Year,
  collision_monthly$Month
))

# Rename columns
names(year_month_df) <- c("Year", "Month", "Collisions")

# Convert Month to ordered factor with month abbreviations
year_month_df$Month <- factor(
  month.abb[as.integer(as.character(year_month_df$Month))],
  levels = month.abb
)

# Convert Year to numeric
year_month_df$Year <- as.integer(as.character(year_month_df$Year))

# Plot heatmap
p5 <- ggplot(year_month_df,
             aes(x = Month, y = Year, fill = Collisions)) +
  geom_tile() +
  labs(
    title = "Traffic Collisions by Month and Year in Berkeley",
    x = "Month",
    y = "Year",
    fill = "Collisions"
  ) +
  theme_minimal()

# Save the figure
ggsave(
  "year_month_heatmap.png",
  plot = p5,
  width = 9,
  height = 6
)