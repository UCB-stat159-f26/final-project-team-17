"""Prepare local RQ2 (group RQ6): when do stops happen?

Run from the ``stops/`` directory, not the repository root:
    python scripts/process_rq2_data.py

Reads ``data/raw/2026-12-10_stop_data_2024_current.csv`` relative to that working
directory. Keeps one row per ``LEA_Record_ID`` and writes ``rq2_stops.csv`` and
``rq2_stops_by_day_hour.csv`` under ``data/processed/``. Recorded date/time is
parsed without timezone conversion. Run this script before the RQ2 analysis
notebook; execute that notebook from ``stops/notebooks/``. See
``stops/README.md`` for the full sequence and required Python packages.
"""
import os
import sys

sys.path.append(os.path.join(os.path.dirname(__file__), ".."))
from src.stop_functions import load_stop_data, add_stop_datetime, one_row_per_stop, stops_by_time
RAW_FILE = "data/raw/2026-12-10_stop_data_2024_current.csv"
OUT_DIR = "data/processed"

os.makedirs(OUT_DIR, exist_ok=True)

df = load_stop_data(RAW_FILE)
df = add_stop_datetime(df)
stops = one_row_per_stop(df)

rq2 = stops[["LEA_Record_ID", "stop_datetime", "TypeOfStopDesc"]].copy()
rq2["day_of_week"] = rq2["stop_datetime"].dt.day_name()
rq2["hour"] = rq2["stop_datetime"].dt.hour
rq2.to_csv(OUT_DIR + "/rq2_stops.csv", index=False)
print("saved:", OUT_DIR + "/rq2_stops.csv", rq2.shape)

time_table = stops_by_time(stops)
time_table.to_csv(OUT_DIR + "/rq2_stops_by_day_hour.csv")
print("saved:", OUT_DIR + "/rq2_stops_by_day_hour.csv", time_table.shape)

print("Done. RQ2 data saved to:", OUT_DIR)
