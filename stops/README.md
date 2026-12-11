# Berkeley Police Stop Data

**Module author:** Sheldon Yuan

This module studies recorded stop reasons and the timing of stops. Its local
question numbers are retained in filenames:

| Local question | Group main report | Research question |
|---|---|---|
| RQ1 | RQ5 | How do stop reasons differ by the perceived race or ethnicity of the person stopped? |
| RQ2 | RQ6 | At what times of day and days of the week do most stops happen? |

## Data and units

The source is [Berkeley Police Department Stop Data (2024–Current)](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/datasets/078f7d987228453ca30cf7a99311d8de/about).
The committed input is `data/raw/2026-12-10_stop_data_2024_current.csv`.
It contains **10,931 person-stop records** across **10,650 distinct
`LEA_Record_ID` values**, with recorded dates from **January 1, 2024 through
May 26, 2026**. The combination of `LEA_Record_ID` and `PersonNum` is unique
in this snapshot. These are person-stop records, not 10,931 distinct people:
the data do not establish whether someone appears at separate stops.

Local RQ1 uses all person-stop records. Local RQ2 keeps the first row for each
stop identifier so stops involving several people count once. The committed
snapshot has matching date/time values across person rows within each stop.
No additional date-window restriction is applied; 2026 is a partial year.

## Reproduce the module

Use a Python environment containing `pandas`, `numpy`, `scipy`, `matplotlib`,
`pytest`, and Jupyter with `nbconvert` and a Python 3 `ipykernel`. These are
the tools required by the existing scripts, tests, and notebooks. The shared
root `environment.yml` declares these dependencies. Create or update the team
environment with `make env`, then activate `stat159-team17` before running
these commands.

Starting in the repository root, prepare the saved tables and run the existing
function tests from **`stops/`**:

```bash
cd stops
python scripts/process_rq1_data.py
python scripts/process_rq2_data.py
python -m pytest tests/
```

Then execute both analysis notebooks from **`stops/notebooks/`**:

```bash
cd notebooks
jupyter nbconvert --to notebook --execute --inplace rq1_stop_reason_by_race.ipynb
jupyter nbconvert --to notebook --execute --inplace rq2_stop_time.ipynb
```

Alternatively, open these notebooks in Jupyter with the selected environment's
Python kernel and run all cells in each notebook. Their working directory must
be `stops/notebooks/`, because they read `../data/processed/` and write to
`../figures/`. The two processing scripts must run before the analysis notebooks.
`notebooks/stop_data.ipynb` is an exploratory raw-data inspection notebook;
running it does not replace the processing scripts.

These commands overwrite the module's saved results and notebook outputs.
They do not require a random seed: the existing calculations are deterministic.
They reproduce the Stops module rather than building the group website.

## Inputs and outputs

All paths in the following table are relative to `stops/`.

| Step | Input | Saved output |
|---|---|---|
| `scripts/process_rq1_data.py` | Committed raw CSV | `data/processed/rq1_stop_reason_by_person.csv`, `rq1_reason_by_race_counts.csv`, `rq1_reason_by_race_props.csv` |
| `scripts/process_rq2_data.py` | Committed raw CSV | `data/processed/rq2_stops.csv`, `rq2_stops_by_day_hour.csv` |
| `notebooks/rq1_stop_reason_by_race.ipynb` | RQ1 counts and proportions | `data/processed/rq1_chi_square_results.csv`, `rq1_std_residuals.csv`; `figures/rq1_reason_by_race.png`, `rq1_residuals.png` |
| `notebooks/rq2_stop_time.ipynb` | Stop-level records and weekday/hour counts | `data/processed/rq2_stops_by_hour.csv`, `rq2_stops_by_day.csv`; `figures/rq2_stops_heatmap.png`, `rq2_stops_by_hour_and_day.png`, `rq2_weekday_vs_weekend.png` |

Each output filename without a repeated directory prefix shares the directory
of the preceding filename in that table cell. The full pipeline produces nine
CSV tables and five PNG figures. The original module narrative is
[`../main narrative/main.ipynb`](../main%20narrative/main.ipynb); the group summary
is [`../index.qmd`](../index.qmd).

## Functions and tests

`src/stop_functions.py` documents each function's inputs, outputs, and
assumptions:

- `load_stop_data`: read the CSV and drop fully missing columns without
  dropping records.
- `add_stop_datetime`: parse recorded date/time without timezone conversion.
- `derive_stop_reason`: assign a reason from three recorded fields, with
  `Other/not recorded` for rows without any of those fields.
- `reason_by_race_table`: combine small perceived-ethnicity groups and return
  counts or within-group proportions. The default threshold is 100 records;
  the RQ1 script explicitly uses 200.
- `one_row_per_stop`: retain the first row for each stop identifier.
- `stops_by_time`: return a Monday–Sunday by hour 0–23 count table.

`tests/test_stop_functions.py` contains eight existing tests covering these
transformations on small constructed inputs. Passing those tests does not
establish the completeness or accuracy of the source records.

## Interpretation and assumptions

- Race/ethnicity is the officer's recorded perception, not self-identification.
  RQ1 proportions are conditional on recorded person-stop rows within each
  perceived group. They are not population stop rates or probabilities of
  being stopped.
- Stop reasons are derived from nonmissing `TrafficViolationType`,
  `BasisOfSuspicion`, and `ProbableCause`. Those fields do not overlap in this
  snapshot. If future records populate several fields, the existing function
  prioritizes traffic violation, then reasonable suspicion, then probable
  cause. `Other/not recorded` does not identify a single substantive reason.
- The chi-square test describes association within the recorded stops. People
  in the same stop and repeated stops of the same person may be dependent;
  the test does not account for that clustering. It does not establish
  discrimination or explain why a difference occurs.
- RQ2 treats the recorded clock as local time and does not convert timezones.
  Counts reflect this snapshot's coverage and have no adjustment for traffic,
  population, police activity, or other exposure measures.
- The weekday/weekend figure averages the five weekday rows or two weekend
  rows of the full-period count table. Its values are **not stops per calendar
  day**. The `weekday_avg` and `weekend_avg` CSV columns use that same definition.
