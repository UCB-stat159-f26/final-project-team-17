
# RQ2: Traffic Collision Patterns by Month and Year
# Data: BPD Collision Data (2011-2025)

library(ggplot2)

# 1. Load data processing functions
source("shared/collision_data_processing.R")

# 2. Read the dataset
collision <- read.csv("data/collision_data.csv")

# 3. Clean collision data
collision_clean <- clean_collision_data(collision)

# 4. Extract year and month
collision_clean$Year <- as.integer(
  format(collision_clean$Date, "%Y")
)

collision_clean$Month <- as.integer(
  format(collision_clean$Date, "%m")
)

# 5. Count collisions by year
yearly_counts <- as.data.frame(
  table(collision_clean$Year)
)

names(yearly_counts) <- c("Year", "Collisions")
yearly_counts$Year <- as.integer(
  as.character(yearly_counts$Year)
)

print(yearly_counts)

# 6. Plot annual collision trends
p2 <- ggplot(yearly_counts, aes(x = Year, y = Collisions)) +
  geom_line(color = "steelblue", linewidth = 1) +
  geom_point(color = "steelblue", size = 2) +
  scale_x_continuous(breaks = 2011:2025) +
  labs(
    title = "Annual Traffic Collisions in Berkeley (2011-2025)",
    x = "Year",
    y = "Number of Collisions"
  ) +
  theme_minimal()

ggsave(
  "RQ2_month_year/yearly_collisions.png",
  plot = p2,
  width = 10,
  height = 5
)
# 7. Count collisions by month
monthly_counts <- as.data.frame(
  table(collision_clean$Month)
)

names(monthly_counts) <- c("Month", "Collisions")

monthly_counts$Month <- factor(
  month.abb[as.integer(as.character(monthly_counts$Month))],
  levels = month.abb
)

print(monthly_counts)

# 8. Plot monthly collision totals
p3 <- ggplot(monthly_counts, aes(x = Month, y = Collisions)) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Monthly Traffic Collisions in Berkeley (2011-2025)",
    x = "Month",
    y = "Number of Collisions"
  ) +
  theme_minimal()

ggsave(
  "RQ2_month_year/monthly_collisions.png",
  plot = p3,
  width = 9,
  height = 5
)
# 9. Calculate average daily collisions by month
days_per_month <- c(
  465, 424, 465, 450, 465, 450,
  465, 465, 450, 465, 450, 465
)

monthly_counts$Daily_Average <-
  monthly_counts$Collisions / days_per_month

print(monthly_counts)

# 10. Plot average daily collisions
p4 <- ggplot(monthly_counts, aes(x = Month, y = Daily_Average)) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Average Daily Traffic Collisions by Month in Berkeley",
    subtitle = "Based on collision records from 2011 to 2025",
    x = "Month",
    y = "Average Collisions per Day"
  ) +
  theme_minimal()

ggsave(
  "RQ2_month_year/monthly_daily_average.png",
  plot = p4,
  width = 9,
  height = 5
)

# 11. Count collisions by year and month
year_month_df <- as.data.frame(
  table(collision_clean$Year, collision_clean$Month)
)

names(year_month_df) <- c("Year", "Month", "Collisions")

year_month_df$Year <- as.integer(
  as.character(year_month_df$Year)
)

year_month_df$Month <- factor(
  month.abb[as.integer(as.character(year_month_df$Month))],
  levels = month.abb
)

# 12. Plot year-month heatmap
p5 <- ggplot(year_month_df,
             aes(x = Month, y = Year, fill = Collisions)) +
  geom_tile() +
  scale_y_continuous(breaks = 2011:2025) +
  labs(
    title = "Traffic Collisions by Month and Year in Berkeley",
    x = "Month",
    y = "Year",
    fill = "Collisions"
  ) +
  theme_minimal()

ggsave(
  "RQ2_month_year/year_month_heatmap.png",
  plot = p5,
  width = 9,
  height = 6
)