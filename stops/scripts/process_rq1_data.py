"""Process the raw stop data for RQ1: stop reason by perceived race/ethnicity.

Run from the repository root or the stops module:
    python stops/scripts/process_rq1_data.py
    python scripts/process_rq1_data.py
"""
from pathlib import Path
import sys

MODULE_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(MODULE_ROOT))
from src.stop_functions import load_stop_data, derive_stop_reason, reason_by_race_table

RAW_FILE = MODULE_ROOT / "data/raw/2026-12-10_stop_data_2024_current.csv"
OUT_DIR = MODULE_ROOT / "data/processed"
MIN_COUNT = 200  
REASON_ORDER = ["Traffic violation", "Reasonable suspicion", "Probable cause", "Other/not recorded"]

OUT_DIR.mkdir(parents=True, exist_ok=True)
df = load_stop_data(RAW_FILE)
df = derive_stop_reason(df)

rq1 = df[["LEA_Record_ID", "PersonNum", "PerceivedEthnicity", "TypeOfStopDesc", "stop_reason"]]
rq1.to_csv(OUT_DIR / "rq1_stop_reason_by_person.csv", index=False)
print("saved:", OUT_DIR / "rq1_stop_reason_by_person.csv", rq1.shape)

counts = reason_by_race_table(rq1, normalize=False, min_count=MIN_COUNT)[REASON_ORDER]
props = reason_by_race_table(rq1, normalize=True, min_count=MIN_COUNT)[REASON_ORDER]

counts.to_csv(OUT_DIR / "rq1_reason_by_race_counts.csv")
print("saved:", OUT_DIR / "rq1_reason_by_race_counts.csv", counts.shape)
props.to_csv(OUT_DIR / "rq1_reason_by_race_props.csv")
print("saved:", OUT_DIR / "rq1_reason_by_race_props.csv", props.shape)

print("Done. RQ1 data saved to:", OUT_DIR)
