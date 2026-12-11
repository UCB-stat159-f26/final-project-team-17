import pandas as pd

WEEKDAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


def load_stop_data(path):
    """Read a stop-data CSV and remove columns that are entirely missing.

    Parameters
    ----------
    path : str or path-like
        CSV path accepted by ``pandas.read_csv``.

    Returns
    -------
    pandas.DataFrame
        All input rows with fully missing columns removed. This function does
        not validate the schema, filter records, or collapse person-stop rows.
    """
    df = pd.read_csv(path)
    df = df.dropna(axis=1, how="all")
    return df


def add_stop_datetime(df):
    """Add the recorded date and time as a timezone-naive datetime column.

    Parameters
    ----------
    df : pandas.DataFrame
        Stop records with string columns ``StopDate`` (MM/DD/YYYY) and
        ``StopTime`` (HH:MM, 24-hour clock).

    Returns
    -------
    pandas.DataFrame
        A copy of the input with ``stop_datetime`` added. The recorded clock
        time is retained without timezone conversion. Invalid nonmissing
        values raise a parsing error; missing values may produce ``NaT``.
    """
    df = df.copy()
    df["stop_datetime"] = pd.to_datetime(df["StopDate"] + " " + df["StopTime"], format="%m/%d/%Y %H:%M")
    return df


def derive_stop_reason(df):
    """Classify each person-stop row using the three recorded reason fields.

    Parameters
    ----------
    df : pandas.DataFrame
        Records containing ``ProbableCause``, ``BasisOfSuspicion``, and
        ``TrafficViolationType``. A nonmissing field identifies its reason.

    Returns
    -------
    pandas.DataFrame
        A copy with ``stop_reason`` added. Rows with no populated reason field
        receive ``Other/not recorded``. If fields overlap, traffic violation
        takes precedence over reasonable suspicion, then probable cause; this
        function does not check mutual exclusivity. These fields do not overlap
        in the committed snapshot.
    """
    df = df.copy()
    df["stop_reason"] = "Other/not recorded"
    df.loc[df["ProbableCause"].notna(), "stop_reason"] = "Probable cause"
    df.loc[df["BasisOfSuspicion"].notna(), "stop_reason"] = "Reasonable suspicion"
    df.loc[df["TrafficViolationType"].notna(), "stop_reason"] = "Traffic violation"
    return df


def reason_by_race_table(df, normalize=True, min_count=100):
    """Cross-tabulate stop reason within recorded perceived-ethnicity groups.

    Parameters
    ----------
    df : pandas.DataFrame
        Person-stop rows containing ``PerceivedEthnicity`` and ``stop_reason``.
    normalize : bool, default True
        Return within-group proportions if True, otherwise return row counts.
    min_count : int, default 100
        Groups with fewer than this many input rows are combined as ``Other``.
        The RQ1 processing script explicitly uses 200.

    Returns
    -------
    pandas.DataFrame
        Observed groups as rows and stop reasons as columns. Proportions use
        each group's included person-stop rows as the denominator, not unique
        people or stops. Pandas crosstab excludes missing group/reason values;
        this function does not add unobserved categories or deduplicate rows.
    """
    race = df["PerceivedEthnicity"]
    counts = race.value_counts()
    small_groups = counts[counts < min_count].index
    race = race.where(~race.isin(small_groups), "Other")
    if normalize:
        return pd.crosstab(race, df["stop_reason"], normalize="index")
    return pd.crosstab(race, df["stop_reason"])


def one_row_per_stop(df):
    """Keep the first input row for each stop identifier.

    Parameters
    ----------
    df : pandas.DataFrame
        Person-stop records containing ``LEA_Record_ID``.

    Returns
    -------
    pandas.DataFrame
        One row per ``LEA_Record_ID``, retaining the first row in input order.
        This assumes the identifier represents one stop and shared stop-level
        attributes agree across its person rows; conflicts are not checked.
    """
    return df.drop_duplicates("LEA_Record_ID")


def stops_by_time(df):
    """Count records in each weekday and hour cell.

    Parameters
    ----------
    df : pandas.DataFrame
        Records with a datetime-like ``stop_datetime`` column. For stop-level
        counts, call ``one_row_per_stop`` before passing the data here.

    Returns
    -------
    pandas.DataFrame
        A 7-by-24 count table ordered Monday through Sunday and hours 0–23,
        with unobserved cells set to zero. Rows missing a datetime are omitted.
        Counts cover the full input period; they are not exposure-adjusted or
        per-calendar-day rates. No deduplication or timezone conversion occurs.
    """
    day = df["stop_datetime"].dt.day_name()
    hour = df["stop_datetime"].dt.hour
    table = pd.crosstab(day, hour)
    return table.reindex(index=WEEKDAYS, columns=range(24), fill_value=0)
