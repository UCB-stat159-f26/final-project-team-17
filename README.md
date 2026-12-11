# Exploring Berkeley Police Department Data

UC Berkeley | STAT 159 Final Project | Team 17

## Project overview

When do people call for police service in Berkeley? Do the most common reasons for calling change between day and night? We explore these questions alongside patterns in traffic collisions, reported crime, and police stops using public records from the Berkeley Police Department.

For calls for service, we compare call volume by hour and examine how the most frequent call types differ between day and night. We also check whether those patterns change when we restrict the analysis to public calls or use a different definition of nighttime. For traffic collisions, we examine variation across days of the week, months, and years.

Data source: [Berkeley Police Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search)

## Repository guide

| Location | Contents |
| --- | --- |
| `calls/` | Calls for service notebooks, R functions, and tests |
| `collision/` | Traffic collision analysis, report, and supporting files |
| `crime/` | Crime analysis files |
| `notebooks/`, `src/`, `tests/` | Analysis notebooks, Python functions, and tests for the stop data analysis |
| `index.qmd`, `_quarto.yml` | Website homepage and Quarto configuration |
| `environment.yml`, `Makefile` | Software dependencies and commands for running the project |
| `ai-documentation.txt` | Team documentation of AI use |

## Set up the environment

You will need Git, Conda, and Make. To get a local copy of the project, run:

```bash
git clone https://github.com/UCB-stat159-f26/final-project-team-17.git
cd final-project-team-17
```

From the repository root, create or update the project environment and activate it:

```bash
make env
conda activate stat159-team17
```

The environment is defined in `environment.yml` so that team members can run the R and Python analyses with a shared set of dependencies.

## Run the tests

From the repository root with the `stat159-team17` environment active, run:

```bash
make test
```

This command runs the R function tests for calls for service, traffic collisions, and crime, followed by the Python function tests for police stops.

## Build the website

From the same environment, run:

```bash
make all
```

This runs `quarto render` on the pages listed in `_quarto.yml` and writes the website to `_site/`. Open `_site/index.html` to view the local build. For the calls analysis, the data-cleaning notebook runs first because the later notebooks use its output.

### Stop Data (`stops/`)

**Author:** Sheldon Yuan

**Data:** Berkeley PD Stop Data (2024 – Current) from the [BPD Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/datasets/078f7d987228453ca30cf7a99311d8de/about), covering Jan 1, 2024 – May 26, 2026 (10,931 people in 10,650 stops). Stops are recorded under California's Racial and Identity Profiling Act (RIPA), with one row per person stopped.

**Research questions**

- **RQ1:** How do stop reasons differ by the perceived race or ethnicity of the person stopped?
- **RQ2:** At what times of day and days of the week do most stops happen?

**Key findings**

- Stop reason is associated with perceived race (chi-square test, χ² = 807.6, df = 15, p < 0.001). About 88% of Asian and Middle Eastern/South Asian people stopped were stopped for traffic violations, while 34% of Black people stopped were stopped on reasonable suspicion.
- Stops peak around 1 p.m. and on Tuesdays–Thursdays, and are fewest around 5 a.m. On weekends, activity shifts to evenings and late nights.

**How to run** (inside the `stat159-team17` environment, from the `stops/` folder)

```bash
cd stops
python scripts/process_rq1_data.py      # raw data -> RQ1 tables
python scripts/process_rq2_data.py      # raw data -> RQ2 tables
python -m pytest tests/                 # 8 tests for src/stop_functions.py
```

Then run `notebooks/rq1_stop_reason_by_race.ipynb` and `notebooks/rq2_stop_time.ipynb`. The scripts must run first, since the notebooks read from `data/processed/`.

See [`stops/README.md`](stops/README.md) for the folder structure, function descriptions, and assumptions.