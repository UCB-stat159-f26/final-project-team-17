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