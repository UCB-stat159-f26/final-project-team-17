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