# Read collision dataset
collision <- read.csv("collision_data.csv")

# Check dataset
dim(collision)
names(collision)
head(collision)

# Check date column
head(collision$Date)

# Check missing dates
sum(is.na(collision$Date) | collision$Date == "")

# Convert Date to date format
collision$Date <- as.Date(collision$Date, format = "%Y-%m-%d")

# Remove records with missing dates
collision_clean <- collision[!is.na(collision$Date), ]

# Check the number of records after cleaning
nrow(collision_clean)

# Check the date and weekday variables
head(collision[, c("Date", "DateTime", "Day.of.Week")])

# Check weekday values
table(collision$Day.of.Week, useNA = "ifany")

# Calculate weekday from Date
collision_clean$weekday_check <- as.POSIXlt(collision_clean$Date)$wday

# Compare calculated weekdays with original values
table(collision_clean$Day.of.Week,
      collision_clean$weekday_check)

# Calculate weekday names from Date
collision_clean$weekday <- weekdays(collision_clean$Date)

# Count collisions by weekday
weekday_counts <- as.data.frame(table(collision_clean$weekday))

# Rename columns
names(weekday_counts) <- c("Weekday", "Collisions")

# Display results
print(weekday_counts)

# Load ggplot2
library(ggplot2)

# Order weekdays from Monday to Sunday
weekday_counts$Weekday <- factor(
  weekday_counts$Weekday,
  levels = c("Monday", "Tuesday", "Wednesday",
             "Thursday", "Friday", "Saturday", "Sunday")
)

# Create a bar chart
p1 <- ggplot(weekday_counts,
             aes(x = Weekday, y = Collisions)) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Traffic Collisions by Day of the Week in Berkeley",
    x = "Day of the Week",
    y = "Number of Collisions"
  ) +
  theme_minimal()

# Save the chart
ggsave("weekday_collisions.png", plot = p1,
       width = 9, height = 5)