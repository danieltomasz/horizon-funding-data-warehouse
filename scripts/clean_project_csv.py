"""
Preprocess data/raw/project.csv → data/raw/project_clean.csv

Why: DuckDB's CSV reader has an edge case where a quoted field ending with an escaped
double-quote (e.g. ...impact."";) is reported as an unterminated quote, even though this
is valid RFC 4180. When DuckDB hits it with ignore_errors=true it silently drops the rest
of the file — a direct read of the raw project.csv yields only ~23 of 22,528 rows. Python's
csv module handles the escaping correctly, so this script re-reads the file and writes a
normalised copy that DuckDB reads cleanly.

The extract also has two defects that shift columns, so rows can't simply be padded or
truncated to 21 fields (see realign()):
- Empty fields are sometimes omitted instead of written as "" (seen for keywords,
  grantDoi, Human-validated and ecSignatureDate) — ~2,200 rows come out short.
- objective/keywords are sometimes wrapped in doubled quotes (""...""), so the reader
  closes the quote early and splits the text at every ';' — ~180 rows come out long.

This runs automatically before every dbt build via the dbt-duckdb plugin in
scripts/dbt_clean_plugin.py (see profiles.yml). You can also run it by hand:
    python scripts/clean_project_csv.py
"""

import csv
import pathlib
import re

SRC = pathlib.Path("data/raw/project.csv")
DST = pathlib.Path("data/raw/project_clean.csv")
NCOLS = 21

DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
TIMESTAMP = re.compile(r"\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}")
HUMAN_VALIDATED = {"true", "false", "NA"}


def realign(row: list[str]) -> list[str] | None:
    """Rebuild one record's 21 columns by locating fields by shape, not position.

    Cols 0-8 (id .. topics) are always in place. ecSignatureDate (col 9) is re-inserted
    if omitted. The contentUpdateDate timestamp marks where objective ends, whatever it
    was split into. In the tail, grantDoi and Human-validated are recognised by value and
    whatever is left between them is keywords. Returns None if there is no timestamp
    anchor (row is too broken to place).
    """
    head, rest = row[:9], row[9:]
    if rest and rest[0] and not DATE.fullmatch(rest[0]):  # ecSignatureDate omitted
        rest = [""] + rest
    head, rest = head + rest[:5], rest[5:]  # cols 9-13: ecSignatureDate .. fundingScheme
    k = next((i for i, v in enumerate(rest) if TIMESTAMP.fullmatch(v)), None)
    if k is None or len(rest) < k + 3:
        return None
    objective = ";".join(rest[:k])
    updated, rcn, *mid, legal_basis = rest[k:]
    human = mid.pop() if mid and mid[-1] in HUMAN_VALIDATED else ""
    doi = mid.pop(0) if mid and mid[0].startswith("10.3030/") else ""
    return head + [objective, updated, rcn, doi, ";".join(mid), human, legal_basis]


def clean_project_csv(src: pathlib.Path = SRC, dst: pathlib.Path = DST) -> int:
    """Write a realigned, DuckDB-readable copy of ``src`` to ``dst``.

    Returns how many rows could not be realigned; those fall back to pad/truncate to 21
    columns, so their columns after objective may be wrong.
    """
    unplaced = 0
    with src.open(encoding="utf-8", errors="replace", newline="") as fin, \
         dst.open("w", encoding="utf-8", newline="") as fout:
        reader = csv.reader(fin, delimiter=";", quotechar='"')
        writer = csv.writer(fout, delimiter=";", quotechar='"', quoting=csv.QUOTE_ALL)
        writer.writerow(next(reader))  # header
        for row in reader:
            fixed = realign(row)
            if fixed is None:
                unplaced += 1
                fixed = (row + [""] * NCOLS)[:NCOLS]
            writer.writerow(fixed)
    return unplaced


def clean_if_stale(src: pathlib.Path = SRC, dst: pathlib.Path = DST) -> str:
    """Regenerate ``dst`` when it is missing or older than ``src`` or this script.

    Returns a short status string. Silently no-ops when ``src`` is absent (e.g. a fresh
    clone before the raw extracts are downloaded) so it never blocks unrelated dbt commands.
    """
    if not src.exists():
        return f"skip: {src} not found"
    newest_input = max(src.stat().st_mtime, pathlib.Path(__file__).stat().st_mtime)
    if dst.exists() and dst.stat().st_mtime >= newest_input:
        return f"up-to-date: {dst}"
    unplaced = clean_project_csv(src, dst)
    warn = f" (WARNING: {unplaced} rows could not be realigned)" if unplaced else ""
    return f"cleaned: {src} -> {dst}{warn}"


if __name__ == "__main__":
    unplaced = clean_project_csv()
    print(f"Written to {DST}; {unplaced} rows could not be realigned")
