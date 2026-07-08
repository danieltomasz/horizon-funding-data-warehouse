"""
Preprocess data/raw/project.csv → data/raw/project_clean.csv

Why: DuckDB's CSV reader has an edge case where a quoted field ending with an escaped
double-quote (e.g. ...impact."";) is reported as an unterminated quote, even though this
is valid RFC 4180. When DuckDB hits it with ignore_errors=true it silently drops the rest
of the file — a direct read of the raw project.csv yields only ~23 of 22,528 rows. Python's
csv module handles the escaping correctly, so this script re-reads the file and writes a
normalised copy that DuckDB reads cleanly.

Side effects of normalisation:
- Rows with fewer than 21 columns are right-padded with empty strings (data quality issue
  in the source — some records are missing the final field).
- Rows with more than 21 columns are truncated (caused by unquoted semicolons in the
  keywords/topics fields in the original file; Python's reader already absorbed these).

This runs automatically before every dbt build via the dbt-duckdb plugin in
scripts/dbt_clean_plugin.py (see profiles.yml). You can also run it by hand:
    python scripts/clean_project_csv.py
"""

import csv
import pathlib

SRC = pathlib.Path("data/raw/project.csv")
DST = pathlib.Path("data/raw/project_clean.csv")
NCOLS = 21


def clean_project_csv(src: pathlib.Path = SRC, dst: pathlib.Path = DST) -> None:
    """Normalise the raw CORDIS project.csv into a DuckDB-readable copy at ``dst``."""
    with src.open(encoding="utf-8", errors="replace", newline="") as fin, \
         dst.open("w", encoding="utf-8", newline="") as fout:
        reader = csv.reader(fin, delimiter=";", quotechar='"')
        writer = csv.writer(fout, delimiter=";", quotechar='"', quoting=csv.QUOTE_ALL)
        for row in reader:
            if len(row) < NCOLS:
                row = row + [""] * (NCOLS - len(row))
            elif len(row) > NCOLS:
                row = row[:NCOLS]
            writer.writerow(row)


def clean_if_stale(src: pathlib.Path = SRC, dst: pathlib.Path = DST) -> str:
    """Regenerate ``dst`` only when it is missing or older than ``src``.

    Returns a short status string. Silently no-ops when ``src`` is absent (e.g. a fresh
    clone before the raw extracts are downloaded) so it never blocks unrelated dbt commands.
    """
    if not src.exists():
        return f"skip: {src} not found"
    if dst.exists() and dst.stat().st_mtime >= src.stat().st_mtime:
        return f"up-to-date: {dst}"
    clean_project_csv(src, dst)
    return f"cleaned: {src} -> {dst}"


if __name__ == "__main__":
    clean_project_csv()
    print(f"Written to {DST}")
