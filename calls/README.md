# Calls for Service (Xiaoyang Yan)

Research questions:

1. How does the number of calls for service vary by hour of day in Berkeley?
2. How do the most common types of calls for service differ between daytime
   and nighttime in Berkeley?

## Folder layout

| Folder | Contents |
|---|---|
| `analysis/` | Four Quarto notebooks, run in this order: `calls_01_clean.qmd` (cleaning), `calls_02_hourly.qmd` (RQ1), `calls_03_day_night.qmd` (RQ2), `calls_04_robustness.qmd` (RQ2 checks). `_metadata.yml` folds the code on these pages |
| `R/` | Functions used by the notebooks: `calls.R` (analysis), `plotting.R` (figure style), `download.R` (data download) |
| `tests/` | `testthat` tests for the functions in `R/` |
| `data/raw/` | Snapshot of the BPD table, downloaded on December 1, 2026 |
| `data/processed/` | Clean table written by `calls_01_clean.qmd` and read by the other three notebooks |
| `results/` | Result tables (CSV) written by the notebooks |
| `figures/` | Figures (PNG) written by the notebooks |
| `scripts/` | `download_calls.R`, to download a new snapshot (not needed to reproduce the report) |

All paths in this folder are relative to `calls/`: the file `calls/.here` makes
`here::here()` point here.

## How to run

From the repository root, inside the project environment:

```bash
make test   # run the tests
make all    # run all notebooks and build the website
```

The bootstrap uses `seed = 159`, so the numbers are the same on every run.
