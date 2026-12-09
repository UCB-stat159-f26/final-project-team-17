# Shared colours and chart style, so every figure in the report looks the same.

library(ggplot2)

REPORT_COLORS <- c(
  Day = "#eb6834",
  Night = "#2a78d6",
  Public = "#1baf7a",
  Officer = "#6250d6",
  Weekday = "#52514e",
  Weekend = "#e87ba4"
)
SINGLE_COLOR <- "#2a78d6"
INK <- "#0b0b0b"
INK_SOFT <- "#52514e"
GRID <- "#e1e0d9"

# Light-to-dark steps of one blue, for values that have an order (such as years).
BLUE_RAMP <- c("#9ec5f4", "#6da7ec", "#3987e5", "#256abf", "#184f95", "#0d366b")


#' The ggplot2 theme used for every figure in the report.
#'
#' @param base_size Base font size in points.
#' @return A ggplot2 theme object; add it to a plot with `+`.
theme_report <- function(base_size = 11) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold", colour = INK),
      plot.title.position = "plot",
      axis.title = element_text(colour = INK_SOFT),
      axis.text = element_text(colour = INK_SOFT),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(colour = GRID, linewidth = 0.4),
      legend.position = "bottom",
      legend.title = element_blank()
    )
}


#' An x axis for hour-of-day charts, labelled "12 am", "3 am", and so on.
#'
#' @return A ggplot2 scale; add it to a plot with `+`.
scale_x_hours <- function() {
  scale_x_continuous(
    name = "Hour of day (Berkeley time)",
    breaks = seq(0, 21, by = 3),
    labels = hour_label(seq(0, 21, by = 3)),
    limits = c(-0.5, 23.5),
    expand = c(0, 0)
  )
}
