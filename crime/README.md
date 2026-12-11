# Crime module -- Yanghong Liu

A standalone R/Quarto analysis of selected Berkeley PD case records, prepared for STAT 159 Project 3. It is organized into data, separate research-question scripts, shared functions, tests, figures, and a narrative report. The module can be rebuilt independently and supplies the Crime results in the team's main narrative.

## Read the results

After rendering, open `reports/final_report_crime_analysis.html`. The source is `final_report_crime_analysis.qmd`. Three executable analysis documents under `analysis/` cover data audit, time patterns, and ZIP concentration. All report HTML files embed their figures and can be read offline.

The member contribution and personal reflection are in [author_contribution_and_reflection.qmd](author_contribution_and_reflection.qmd), rendered to `reports/author_contribution_and_reflection.html`.

The principal findings are window-sensitive temporal comparisons and persistent baseline ZIP membership with changing shares. Exact numeric values are generated from the fixed snapshot, never manually inserted into saved result tables.

RStudio users can open `Crime.Rproj` to use the module as the working directory.

## Environment and commands

From the repository root:

```bash
make -C crime env
conda activate stat159-crime
make -C crime all
```

`env` creates or updates the environment specified in `crime/environment.yml`. R 4.5, ggplot2, dplyr, tidyr, readr, testthat, knitr, rmarkdown, jsonlite, Quarto 1.11, Python 3 and Make are declared. Exact versions from the executed R process are saved to `tables/session_info.txt`. There are no random procedures in the main analysis, so no seed is needed.

Useful alternatives:

```bash
make -C crime check-data  # verify fixed snapshot hashes, offline
make -C crime test        # meaningful function tests
make -C crime verify-results # independent Python recomputation against R tables
make -C crime analysis    # regenerate all tables and figures without HTML
make -C crime report      # regenerate numeric results, then render the report
```

The Makefile runs inside `crime/`, so source code contains no machine-specific absolute paths. Activate the declared conda environment before running it: package activation supplies Quarto's runtime paths. The Makefile puts the active environment's `bin` directory first and uses `DENO_DOM_PLUGIN` to resolve Quarto's DOM library, avoiding a build-machine path retained by the tested conda package. Quarto on `PATH` takes priority over the original checkout's optional local CLI under ignored `work/quarto/`; that local CLI is not part of the portable archive. `QUARTO`, `RSCRIPT` and `PYTHON` can also be overridden. Network access is not required for analysis once dependencies are installed.

A fresh macOS arm64 conda installation has been used to rebuild the module without any existing results. The independent result checks passed. Compared with the earlier R 4.5.0 run, 24 of 25 CSVs were byte-identical; 29 moving-average cells in the remaining file differed by at most `2e-13`, below the `1e-10` comparison tolerance. Dates and case counts were unchanged. See `VERIFICATION.md` and `tables/fresh_environment_verification.json`. Linux/Binder execution remains a group integration check.

## Data and definitions

- Frozen official snapshot: `data/raw/berkeley_cases_2026-12-09.csv.gz`.
- Source URL, metadata, dates and SHA-256: `data/source_manifest.json` and `data/source_item_metadata.json`.
- All 41 source incident labels and inclusion decisions: `data/category_mapping.csv`.
- Main window: 2016-2025; 2026 retained for audit only.
- RQ1: 27 selected labels, one observation per Case Number.
- RQ2: eight theft/burglary/vehicle-theft labels, retaining all reported ZIP labels.
- Baseline hotspot selection uses only 2016-2019; later membership is not used to choose the baseline top three.

Read `data/README.md` for the treatment of timestamps, multiple statute rows, non-crime events, ZIP labels, missingness and the City's warning about temporal comparability. These are descriptive record counts, not population crime rates or causal pandemic estimates. The default pipeline never updates the snapshot silently. A source update requires a new filename, manifest and audited category mapping, followed by full regeneration.

## Module layout

```text
crime/
  data/raw/                       fixed compressed source
  data/processed/                 reproducible intermediate (ignored)
  data/category_mapping.csv       explicit analytical definitions
  shared/crime_processing.R       seven documented processing interfaces
  shared/crime_plotting.R         consistent plot/export helpers
  scripts/01_clean.R              case validation, audit and intermediate
  RQ1_time/crime_rq1.R            monthly, category and sensitivity analysis
  RQ2_space/crime_rq2.R           ZIP, subtype and fixed-hotspot analysis
  scripts/04_report_values.R      saved narrative inputs
  analysis/                      three executable Quarto notebooks
  tests/                         unit tests and independent check materials
  tables/                        regenerated machine-readable results
  figures/                       regenerated PNG figures
  final_report_crime_analysis.qmd main narrative (reads saved outputs)
  author_contribution_and_reflection.qmd member contribution and reflection
  reports/                       self-contained rendered HTML (ignored)
  Makefile, environment.yml       module-level reproduction support
```

`make all` validates data and runs tests, executes the three notebooks in order, and renders the narrative and reflection. It then independently recomputes and compares 1,665 numeric cells using Python standard-library code. `make analysis` runs the same analysis scripts directly. Source documentation records inputs, types and outputs. Tests cover duplicate statutes, conflicting case attributes, unknown mappings, valid dates, period endpoints, zero cells, unknown monthly coverage, denominators, empty results, deterministic ties and baseline selection.

## Group integration notes

The repository-root [main narrative](../index.qmd) summarizes the Crime questions as RQ3-4 and reads this module's saved tables. Its presentation figures are rebuilt separately by [report/prepare_figures.R](../report/prepare_figures.R); the original analysis figures remain in `crime/figures/`. See [the main narrative's rebuild instructions](../report/README.md) for that presentation step.

The root `make all` now includes the three Crime analysis notebooks and Crime report in the team website build. Crime also retains its own Makefile and environment for an independent module rebuild, including its tests and verification checks. When Crime inputs or analysis code change, run `make -C crime all` before refreshing the main narrative's presentation figures and HTML. Website navigation and publication are coordinated at group level.

## Attribution and licenses

Code in this module, including R and Python scripts, functions, tests, the Makefile, and code in the analysis documents, is covered by the repository-wide [BSD-3-Clause license](../LICENSE). Original report prose and generated figures are offered under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with attribution to Yanghong Liu. BPD data retain their provider's terms and notices; no new license is applied to the source data.

## AI use

I used Codex to discuss our project plan and improve our approach based on those discussions. Codex also helped write and debug the data-cleaning and analysis code. I used it to write tests and interpret the results of the checks.
