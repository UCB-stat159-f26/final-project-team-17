import pandas as pd

WEEKDAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


def load_stop_data(path):
    df = pd.read_csv(path)
    df = df.dropna(axis=1, how="all")
    return df


def add_stop_datetime(df):
    df = df.copy()
    df["stop_datetime"] = pd.to_datetime(df["StopDate"] + " " + df["StopTime"], format="%m/%d/%Y %H:%M")
    return df


def derive_stop_reason(df):
    df = df.copy()
    df["stop_reason"] = "Other/not recorded"
    df.loc[df["ProbableCause"].notna(), "stop_reason"] = "Probable cause"
    df.loc[df["BasisOfSuspicion"].notna(), "stop_reason"] = "Reasonable suspicion"
    df.loc[df["TrafficViolationType"].notna(), "stop_reason"] = "Traffic violation"
    return df


def reason_by_race_table(df, normalize=True, min_count=100):
    race = df["PerceivedEthnicity"]
    counts = race.value_counts()
    small_groups = counts[counts < min_count].index
    race = race.where(~race.isin(small_groups), "Other")
    if normalize:
        return pd.crosstab(race, df["stop_reason"], normalize="index")
    return pd.crosstab(race, df["stop_reason"])


def one_row_per_stop(df):
    return df.drop_duplicates("LEA_Record_ID")


def stops_by_time(df):
    day = df["stop_datetime"].dt.day_name()
    hour = df["stop_datetime"].dt.hour
    table = pd.crosstab(day, hour)
    return table.reindex(index=WEEKDAYS, columns=range(24), fill_value=0)
    