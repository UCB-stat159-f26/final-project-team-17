# RQ1: Traffic Collisions by Day of the Week in Berkeley
# Data: BPD Collision Data (2011-2025)

library(ggplot2)

# 1. Load data processing functions
source("shared/collision_data_processing.R")

# 2. Read the dataset
collision <- read.csv("data/collision_data.csv")

# 3. Clean collision data
collision_clean <- clean_collision_data(collision)

# 4. Count collisions by weekday
weekday_counts <- count_weekday_collisions(collision_clean)

print(weekday_counts)

# 5. Create bar chart
p1 <- ggplot(weekday_counts,
             aes(x = Weekday, y = Collisions)) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Traffic Collisions by Day of the Week in Berkeley (2011-2025)",
    x = "Day of the Week",
    y = "Number of Collisions"
  ) +
  theme_minimal()

# 6. Save figure
ggsave(
  "RQ1_weekday/weekday_collisions.png",
  plot = p1,
  width = 9,
  height = 5
)