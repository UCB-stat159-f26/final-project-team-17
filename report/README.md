# Main Narrative presentation files

`index.qmd` is the team report, in the order Calls for Service (RQ1–2),
Crime (RQ3–4), Stops (RQ5–6), and Collisions (RQ7–8).

This directory holds presentation copies of its eleven figures and a stylesheet
used only by that page. The original module code, data, results and figures
remain the sources for the analysis. The SVG copies use common fonts, widths,
legends and percentage axes. Captions and interpretation stay in `index.qmd`.

## Rebuild

From the repository root, in the project environment:

```sh
Rscript --vanilla report/prepare_figures.R
quarto render index.qmd --to html
```

Figure preparation requires R packages `ggplot2`, `dplyr`, `tidyr`, `readr`,
`scales` and `svglite`. Rendering also requires Quarto, `knitr` and `rmarkdown`.
The committed SVGs allow the narrative to render without running the figure
script. Rebuild the SVGs after updating any of their source summaries.

The page itself reads eleven saved summary CSVs, formats two small Crime
tables, and displays the figures. It performs no raw-data cleaning, bootstrap
resampling or model fitting. Figure preparation is a separate step. It reads
saved summaries for Calls, Crime and Stops; for Collisions, it calls Jiayi's
original cleaning and counting functions because that module has no saved
summary tables in this branch. Calendar-day adjustment uses the same
2011–2025 calendar, including leap days.

## Figure sources

Paths below are relative to the repository root. Each output is in
`report/figures/`.

| Output SVG | Inputs |
|---|---|
| `calls_hourly_overall.svg` | `calls/results/calls_hourly_profile.csv` |
| `calls_types_day_night.svg` | `calls/results/calls_types_day_night.csv` |
| `monthly_total.svg` | `crime/tables/monthly_total.csv` |
| `baseline_hotspot_tracking.svg` | `crime/tables/baseline_hotspots.csv`, `crime/tables/baseline_hotspot_combined.csv` |
| `rq1_reason_by_race.svg` | `stops/data/processed/rq1_reason_by_race_props.csv`, `rq1_reason_by_race_counts.csv` in the same directory |
| `rq2_stops_heatmap.svg` | `stops/data/processed/rq2_stops_by_day_hour.csv`, `rq2_stops_by_day.csv`, `rq2_stops_by_hour.csv` in the same directory |
| `weekday_collisions.svg` | `collision/data/collision_data.csv`, `collision/shared/collision_data_processing.R` |
| `yearly_collisions.svg` | Same Collision inputs |
| `monthly_collisions.svg` | Same Collision inputs |
| `monthly_daily_average.svg` | Same Collision inputs and calendar-day counts |
| `year_month_heatmap.svg` | Same Collision inputs, grouped by year and month |

The script checks shares against their counts and denominators, the saved
Crime trailing mean, the Stops heatmap margins, and Collision weekday,
year and month totals. The Collision heatmap is also checked for all 180
year-month cells and agreement with both annual and monthly totals.
These are checks against the current fixed snapshots,
not checks of historical completeness or the statistical assumptions.
If the snapshots change, review the results before updating those expected
values.

Calls' hourly band remains the 10th–90th percentiles of daily counts, not a
confidence interval. The Calls type chart omits “All other types” only from
the display; its records stay in both denominators. Stops' reason shares use
person-stop observations, while the heatmap uses distinct stop IDs. Crime's
ZIP series follows the same baseline-selected set across periods.

`narrative.css` is loaded from the page's YAML and scopes its rules to the
report body. Website configuration, navigation and publication are managed
separately by the team website maintainer.
