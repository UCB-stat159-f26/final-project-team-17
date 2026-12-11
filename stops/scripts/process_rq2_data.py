"""Process the raw stop data for RQ2: when do stops happen?

Run from the repository root or the stops module:
    python stops/scripts/process_rq2_data.py
    python scripts/process_rq2_data.py
"""
from pathlib import Path
import sys

MODULE_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(MODULE_ROOT))
from src.stop_functions import load_stop_data, add_stop_datetime, one_row_per_stop, stops_by_time
RAW_FILE = MODULE_ROOT / "data/raw/2026-12-10_stop_data_2024_current.csv"
OUT_DIR = MODULE_ROOT / "data/processed"

OUT_DIR.mkdir(parents=True, exist_ok=True)

df = load_stop_data(RAW_FILE)
df = add_stop_datetime(df)
stops = one_row_per_stop(df)

rq2 = stops[["LEA_Record_ID", "stop_datetime", "TypeOfStopDesc"]].copy()
rq2["day_of_week"] = rq2["stop_datetime"].dt.day_name()
rq2["hour"] = rq2["stop_datetime"].dt.hour
rq2.to_csv(OUT_DIR / "rq2_stops.csv", index=False)
print("saved:", OUT_DIR / "rq2_stops.csv", rq2.shape)

time_table = stops_by_time(stops)
time_table.to_csv(OUT_DIR / "rq2_stops_by_day_hour.csv")
print("saved:", OUT_DIR / "rq2_stops_by_day_hour.csv", time_table.shape)

print("Done. RQ2 data saved to:", OUT_DIR)
