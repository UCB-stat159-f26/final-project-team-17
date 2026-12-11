import numpy as np
import pandas as pd

from src.stop_functions import (load_stop_data, add_stop_datetime, derive_stop_reason, reason_by_race_table, one_row_per_stop, stops_by_time)


def make_fake_stops():
    return pd.DataFrame({
        "LEA_Record_ID": ["A", "A", "B", "C"],
        "StopDate": ["01/01/2024", "01/01/2024", "01/02/2024", "01/07/2024"],
        "StopTime": ["13:30", "13:30", "08:05", "23:59"],
        "PerceivedEthnicity": ["White", "White", "Black/African American", "Asian"],
        "TrafficViolationType": ["Moving violation", "Moving violation", np.nan, np.nan],
        "BasisOfSuspicion": [np.nan, np.nan, "Matched suspect description", np.nan],
        "ProbableCause": [None, None, None, None],
    })


def test_load_stop_data_drops_empty_columns(tmp_path):
    path = tmp_path / "fake.csv"
    df = make_fake_stops()
    df["EmptyColumn"] = np.nan
    df.to_csv(path, index=False)
    out = load_stop_data(path)
    assert "EmptyColumn" not in out.columns
    assert len(out) == 4


def test_add_stop_datetime():
    out = add_stop_datetime(make_fake_stops())
    assert out["stop_datetime"].iloc[0] == pd.Timestamp("2024-01-01 13:30")
    assert out["stop_datetime"].iloc[3] == pd.Timestamp("2024-01-07 23:59")


def test_derive_stop_reason():
    df = make_fake_stops()
    df.loc[3, "ProbableCause"] = "Officer witnessed commission of a crime"
    out = derive_stop_reason(df)
    assert list(out["stop_reason"]) == ["Traffic violation", "Traffic violation", "Reasonable suspicion", "Probable cause"]


def test_derive_stop_reason_other():
    out = derive_stop_reason(make_fake_stops())
    assert out["stop_reason"].iloc[3] == "Other/not recorded"


def test_stops_by_time():
    df = one_row_per_stop(add_stop_datetime(make_fake_stops()))
    table = stops_by_time(df)
    assert table.shape == (7, 24)
    assert table.values.sum() == 3
    assert table.loc["Monday", 13] == 1     
    assert table.loc["Tuesday", 8] == 1     
    assert table.loc["Sunday", 23] == 1    

def test_reason_by_race_table_rows_sum_to_one():
    df = derive_stop_reason(make_fake_stops())
    table = reason_by_race_table(df, min_count=1)
    assert np.allclose(table.sum(axis=1), 1)


def test_reason_by_race_table_merges_small_groups():
    df = derive_stop_reason(make_fake_stops())
    table = reason_by_race_table(df, normalize=False, min_count=2)
    assert set(table.index) == {"White", "Other"}
    assert table.loc["Other"].sum() == 2


def test_one_row_per_stop():
    out = one_row_per_stop(make_fake_stops())
    assert len(out) == 3
    assert out["LEA_Record_ID"].is_unique
    