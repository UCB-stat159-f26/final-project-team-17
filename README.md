# Exploring Berkeley Police Department Data

[![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/UCB-stat159-f26/final-project-team-17/HEAD)
UC Berkeley | STAT 159 Final Project | Team 17

## Team Members

- Xiaoyang Yan — Calls for Service
- Yanghong Liu — Crime Data
- Sheldon Yuan — Stop Data
- Jiayi Wu — Collision Data

## Project Overview

This project explores four publicly available datasets from the Berkeley
Police Department to better understand patterns in calls for service,
reported crime, police stops, and traffic collisions.

Our goal is to investigate how these patterns vary across time, location,
and different categories of police records. Rather than reproducing
existing reports, we develop eight research questions and conduct our
own analyses using R and Python.

We also focus on reproducibility by organizing our code into reusable
functions, testing those functions, maintaining a shared software
environment, and automating the analysis workflow through a Makefile.

## Data Sources

All four datasets are available through the
[Berkeley Police Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search).

| Dataset | Analysis Period |
| --- | --- |
| Calls for Service | January 2021 – October 2026 |
| Crime Data | 2016–2025 |
| Stop Data | January 2024 – May 2026 |
| Collision Data | 2011–2025 |

The datasets contain administrative police records rather than a random
sample of Berkeley residents. Each analysis uses its own data-cleaning
procedures, observation units, and relevant time periods.

## Research Questions

### Calls for Service — Xiaoyang Yan

- **RQ1:** How does the number of calls for service vary by hour of day?
- **RQ2:** How do the most common call types differ between daytime
  and nighttime?

### Crime Data — Yanghong Liu

- **RQ3:** How do the volume and composition of selected recorded crime
  cases change across different time periods?
- **RQ4:** Which reported ZIP codes have the greatest concentration of
  selected theft and burglary records, and do these patterns persist
  over time?

### Stop Data — Sheldon Yuan

- **RQ5:** How do recorded stop reasons differ by perceived race or
  ethnicity?
- **RQ6:** At what times of day and days of the week do most police
  stops occur?

### Collision Data — Jiayi Wu

- **RQ7:** How does the number of reported traffic collisions vary by
  day of the week?
- **RQ8:** How do traffic collision patterns vary by month and year?

The research questions are numbered across the entire team. Individual
analysis files may retain their original RQ1 and RQ2 labels.

## Repository Structure

| Location | Description |
| --- | --- |
| `calls/` | Calls for Service data, R functions, notebooks, tests, and figures |
| `crime/` | Crime data, processing scripts, notebooks, tests, and report |
| `stops/` | Stop data, Python functions, notebooks, tests, and figures |
| `collision/` | Collision data, R scripts, tests, notebook, report, and figures |
| `index.qmd` | Main website page and team narrative |
| `_quarto.yml` | Quarto website configuration |
| `contribution and reflection.qmd` | Team members' contributions and personal reflections |
| `environment.yml` | Shared R and Python software environment |
| `Makefile` | Commands for environment setup, testing, and rendering |
| `ai-documentation.txt` | Documentation of the team's AI usage |
| `LICENSE` | Licensing information |
| `.gitignore` | Rules for excluding unnecessary files |

## Software Environment

This project uses both R and Python for data cleaning, statistical
analysis, visualization, and testing. Quarto is used to present the
analysis notebooks and the final team report.

The required dependencies are listed in `environment.yml`.

### 1. Clone the repository

```bash
git clone https://github.com/UCB-stat159-f26/final-project-team-17.git
cd final-project-team-17
```

### 2. Create and activate the environment

```bash
make env
conda activate stat159-team17
```

If Conda has not been initialized in the current Bash terminal, run:

```bash
eval "$(conda shell.bash hook)"
conda activate stat159-team17
```

## Testing

With the project environment activated, run:

```bash
make test
```

This command runs the function tests for all four analyses, including
R tests for Calls for Service, Crime, and Collision Data, as well as
Python tests for Stop Data.

All four modules passed their function tests in the shared environment
during our integration testing on DataHub.

## Reproducing the Analysis

To build the project website, run:

```bash
make all
```

The generated website is stored in the `_site/` directory and can be
viewed by opening `_site/index.html`.

The Makefile runs the data processing and analysis notebooks, regenerates
all eleven main report figures, and renders the project website.

The complete workflow was successfully tested from a fresh clone on DataHub.

## Project Website and Binder

- [Project Website](https://ucb-stat159-f26.github.io/final-project-team-17/)
- [Launch Binder](https://mybinder.org/v2/gh/UCB-stat159-f26/final-project-team-17/HEAD)

The project website is hosted on GitHub Pages. Binder allows readers
to access the computational environment and reproduce our analyses.

## Author Contributions and Reflections

Each team member contributed their own research questions, data analysis,
reusable functions, tests, and written explanations.

Detailed contributions and personal reflections are documented in
`contribution and reflection.qmd`.

## AI Documentation

Our team has documented the use of AI tools throughout the project,
including assistance with debugging, code organization, statistical
methods, testing, and writing.

Individual disclosures are available in `ai-documentation.txt`.

## License

The project code is licensed under the BSD 3-Clause License. Original
written materials and figures are licensed under CC BY 4.0.

The original datasets remain subject to the terms of their data provider.

See the `LICENSE` file for additional details.