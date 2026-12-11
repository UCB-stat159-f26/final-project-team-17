"""Compare CSV rebuilds, retaining exact text and allowing tiny float differences.

Usage: python tests/independent/compare_rebuild.py REFERENCE_TABLES REBUILT_TABLES
Exit nonzero for missing files, changed schemas/text/counts, or numeric drift.
This cross-environment check complements the independent calculation checks.
"""
import csv
from decimal import Decimal, InvalidOperation
import json
from pathlib import Path
import sys


def compare(reference, rebuilt, tolerance=Decimal("1e-10")):
    """Return comparison counts; raise AssertionError on a material difference."""
    old_files = {p.name: p for p in Path(reference).glob("*.csv")}
    new_files = {p.name: p for p in Path(rebuilt).glob("*.csv")}
    assert old_files and old_files.keys() == new_files.keys(), "CSV file set differs"
    byte_identical = 0
    numerical_differences = []
    compared_cells = 0
    for name, old in sorted(old_files.items()):
        new = new_files[name]
        byte_identical += old.read_bytes() == new.read_bytes()
        with old.open(newline="") as old_file, new.open(newline="") as new_file:
            before = list(csv.reader(old_file))
            after = list(csv.reader(new_file))
        assert before[0] == after[0], f"{name}: schema differs"
        assert len(before) == len(after), f"{name}: row count differs"
        for row_number, (left, right) in enumerate(zip(before[1:], after[1:]), 2):
            assert len(left) == len(right) == len(before[0]), f"{name}: row width differs"
            for column, a, b in zip(before[0], left, right):
                compared_cells += 1
                if a == b:
                    continue
                location = f"{name}:{row_number}:{column}"
                try:
                    da, db = Decimal(a), Decimal(b)
                except InvalidOperation as error:
                    raise AssertionError(f"{location}: text differs") from error
                assert da.is_finite() and db.is_finite(), f"{location}: non-finite values differ"
                # Integer counts/identifiers must not receive floating tolerance.
                if a.lstrip("-").isdigit() and b.lstrip("-").isdigit():
                    assert a == b, f"{location}: integer differs"
                delta = abs(da - db)
                assert delta <= tolerance, f"{location}: numeric difference {delta}"
                numerical_differences.append({"file": name, "row": row_number,
                                              "column": column, "absolute_difference": str(delta)})
    return {"status": "PASS", "csv_files_compared": len(old_files),
            "csv_files_byte_identical": byte_identical, "compared_cells": compared_cells,
            "tolerance": str(tolerance), "numeric_format_or_roundoff_differences": numerical_differences,
            "maximum_absolute_difference": str(max((Decimal(x["absolute_difference"])
                                                     for x in numerical_differences), default=Decimal(0)))}


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    print(json.dumps(compare(sys.argv[1], sys.argv[2]), indent=2))
