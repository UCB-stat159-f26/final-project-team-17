"""Reusable transformations for the original Berkeley stop analyses.

RQ1 retains one record per person. RQ2 reduces records to one per stop. The
reason precedence and small-group threshold are the original analysis rules.
"""

import pandas as pd

WEEKDAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


def load_stop_data(path):
    """Read a CSV snapshot and remove columns that contain only missing values.

    Parameters
    ----------
    path : str or pathlib.Path
        Local CSV snapshot to read.

    Returns
    -------
    pandas.DataFrame
        All source rows, with entirely empty columns removed.
    """
    df = pd.read_csv(path)
    df = df.dropna(axis=1, how="all")
    return df


def add_stop_datetime(df):
    """Return a copy with a naive local ``stop_datetime`` timestamp column.

    ``df`` is a DataFrame with StopDate in MM/DD/YYYY format and StopTime in
    HH:MM format. Invalid date/time text raises pandas' parsing error. Source
    rows and columns are retained, and no timezone conversion is performed.
    """
    df = df.copy()
    df["stop_datetime"] = pd.to_datetime(df["StopDate"] + " " + df["StopTime"], format="%m/%d/%Y %H:%M")
    return df


def derive_stop_reason(df):
    """Return a copy with the original four-category ``stop_reason`` label.

    ``df`` must contain ProbableCause, BasisOfSuspicion and TrafficViolationType.
    A nonmissing traffic-violation value takes precedence over reasonable
    suspicion, which takes precedence over probable cause. Rows without any
    of these values receive Other/not recorded. No source rows are removed.
    """
    df = df.copy()
    df["stop_reason"] = "Other/not recorded"
    df.loc[df["ProbableCause"].notna(), "stop_reason"] = "Probable cause"
    df.loc[df["BasisOfSuspicion"].notna(), "stop_reason"] = "Reasonable suspicion"
    df.loc[df["TrafficViolationType"].notna(), "stop_reason"] = "Traffic violation"
    return df


def reason_by_race_table(df, normalize=True, min_count=100):
    """Cross-tabulate person-level reasons by perceived ethnicity.

    Parameters
    ----------
    df : pandas.DataFrame
        Person-level records with PerceivedEthnicity and stop_reason columns.
    normalize : bool, default True
        Return row shares if True, otherwise raw person counts.
    min_count : int, default 100
        Ethnicity labels with fewer than this many records are pooled as Other.
        The research-question script explicitly uses the original value 200.

    Returns
    -------
    pandas.DataFrame
        A race-by-reason table. pandas.crosstab's existing missing-value
        treatment is retained; input records are not deduplicated here.
    """
    race = df["PerceivedEthnicity"]
    counts = race.value_counts()
    small_groups = counts[counts < min_count].index
    race = race.where(~race.isin(small_groups), "Other")
    if normalize:
        return pd.crosstab(race, df["stop_reason"], normalize="index")
    return pd.crosstab(race, df["stop_reason"])


def one_row_per_stop(df):
    """Return the first source record for each unique LEA_Record_ID.

    ``df`` is a person-level DataFrame containing LEA_Record_ID. This preserves
    the original RQ2 counting rule: multiple people in a stop count once.
    """
    return df.drop_duplicates("LEA_Record_ID")


def stops_by_time(df):
    """Count stop records in a complete Monday-to-Sunday by hour table.

    ``df`` must already have one row per stop and a datetime-typed
    stop_datetime column. The returned DataFrame has seven weekday rows and
    24 hour columns, with zero counts for unobserved day/hour combinations.
    """
    day = df["stop_datetime"].dt.day_name()
    hour = df["stop_datetime"].dt.hour
    table = pd.crosstab(day, hour)
    return table.reindex(index=WEEKDAYS, columns=range(24), fill_value=0)
