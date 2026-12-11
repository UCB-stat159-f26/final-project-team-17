# Plotting and export helpers for the Crime module.
# All paths are relative to crime/, the documented working directory.

suppressPackageStartupMessages(library(ggplot2))

# Format numeric axes without adding a dependency beyond ggplot2.
crime_count_labels <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
crime_percent_labels <- function(x) paste0(format(round(100 * x, 1), trim = TRUE), "%")

# Return a consistent, restrained theme suitable for exported report figures.
crime_theme <- function(base_size = 11) {
  theme_minimal(base_size = base_size, base_family = "sans") +
    theme(
      plot.title = element_text(face = "bold", size = base_size + 3, colour = "#203343"),
      plot.subtitle = element_text(colour = "#4D5D69", margin = margin(b = 12)),
      plot.caption = element_text(size = base_size - 2, colour = "#5D6770", hjust = 0),
      plot.title.position = "plot", plot.caption.position = "plot",
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#E7ECEF", linewidth = 0.3),
      strip.text = element_text(face = "bold", colour = "#203343"),
      legend.position = "bottom", legend.title = element_blank(),
      axis.title = element_text(colour = "#334653"),
      plot.margin = margin(16, 18, 14, 12)
    )
}

# Generate a named palette so category colours remain consistent across figures.
crime_palette <- function(categories) {
  categories <- sort(unique(as.character(categories)))
  palette <- setNames(grDevices::hcl.colors(length(categories), palette = "Dark 3"), categories)
  fixed <- c("Other selected offenses" = "#B48753", "Property-related" = "#237E88",
             "Violence-related" = "#6D819F")
  common <- intersect(names(fixed), categories)
  palette[common] <- fixed[common]
  palette
}

# Export a fixed-size PNG. White background avoids viewer-dependent transparency.
save_crime_plot <- function(plot, filename, width = 10, height = 6) {
  dir.create("figures", recursive = TRUE, showWarnings = FALSE)
  ggplot2::ggsave(file.path("figures", filename), plot = plot,
                 width = width, height = height, units = "in", dpi = 200,
                 bg = "white", limitsize = TRUE)
  invisible(plot)
}

# Export machine-readable results; blank cells represent missing/undefined values.
write_crime_table <- function(table, filename) {
  dir.create("tables", recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(table, file.path("tables", filename), na = "")
  invisible(table)
}

crime_main_periods <- c("2016-2019", "2020-2021", "2022-2025")
crime_period_colours <- c("2016-2019" = "#667D91", "2020-2021" = "#C88942", "2022-2025" = "#147D83")
