"""Prepare local RQ1 (group RQ5): stop reason by perceived race/ethnicity.

Run from the ``stops/`` directory, not the repository root:
    python scripts/process_rq1_data.py

Reads ``data/raw/2026-12-10_stop_data_2024_current.csv`` relative to that working
directory. Writes person-stop rows, group counts, and within-group proportions
to ``data/processed/rq1_*.csv``. Groups with fewer than 200 person-stop rows are
combined as Other. Run this script before the RQ1 analysis notebook; execute
that notebook from ``stops/notebooks/``. See ``stops/README.md`` for the full
sequence and required Python packages.
"""
import os
import sys
sys.path.append(os.path.join(os.path.dirname(__file__), ".."))
from src.stop_functions import load_stop_data, derive_stop_reason, reason_by_race_table

RAW_FILE = "data/raw/2026-12-10_stop_data_2024_current.csv"
OUT_DIR = "data/processed"
MIN_COUNT = 200  
REASON_ORDER = ["Traffic violation", "Reasonable suspicion", "Probable cause", "Other/not recorded"]

os.makedirs(OUT_DIR, exist_ok=True)
df = load_stop_data(RAW_FILE)
df = derive_stop_reason(df)

rq1 = df[["LEA_Record_ID", "PersonNum", "PerceivedEthnicity", "TypeOfStopDesc", "stop_reason"]]
rq1.to_csv(OUT_DIR + "/rq1_stop_reason_by_person.csv", index=False)
print("saved:", OUT_DIR + "/rq1_stop_reason_by_person.csv", rq1.shape)

counts = reason_by_race_table(rq1, normalize=False, min_count=MIN_COUNT)[REASON_ORDER]
props = reason_by_race_table(rq1, normalize=True, min_count=MIN_COUNT)[REASON_ORDER]

counts.to_csv(OUT_DIR + "/rq1_reason_by_race_counts.csv")
print("saved:", OUT_DIR + "/rq1_reason_by_race_counts.csv", counts.shape)
props.to_csv(OUT_DIR + "/rq1_reason_by_race_props.csv")
print("saved:", OUT_DIR + "/rq1_reason_by_race_props.csv", props.shape)

print("Done. RQ1 data saved to:", OUT_DIR)
