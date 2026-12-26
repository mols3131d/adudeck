"""Compare the rows that reach an aggregate with and without an income filter."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

import duckdb

# Synthetic applications. Income is in thousands of dollars.
APPLICATIONS = [
    (1, 2024, "CA", None),
    (2, 2024, "NY", None),
    (3, 2025, "CA", None),
    (4, 2025, "CA", 0),
    (5, 2025, "NY", 50),
    (6, 2025, "NY", 80),
    (7, 2025, "NY", 100),
    (8, 2025, "NY", None),
]

PROFILE = """
SELECT count(*) AS applications,
       count(income) AS reported,
       round(100.0 * (count(*) - count(income)) / nullif(count(*), 0), 2)
           AS missing_pct
FROM read_parquet(?)
WHERE activity_year = ?
"""


def investigate(year: int, known_only: bool):
    query = PROFILE.strip()
    if known_only:
        query += "\n  AND income IS NOT NULL"

    with TemporaryDirectory() as folder, duckdb.connect(":memory:") as db:
        path = str(Path(folder) / "applications.parquet")
        db.execute("""
            CREATE TABLE loans (
                id INTEGER, activity_year INTEGER, state_code VARCHAR, income INTEGER
            )
        """)
        db.executemany("INSERT INTO loans VALUES (?, ?, ?, ?)", APPLICATIONS)
        db.execute("COPY loans TO ? (FORMAT PARQUET)", [path])

        params = [path, year]
        result = db.execute(query, params)
        columns = [column[0] for column in result.description]
        rows = result.fetchall()
        plan = db.execute("EXPLAIN ANALYZE " + query, params).fetchone()[1]
        return query, columns, rows, plan


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("year", type=int)
    parser.add_argument(
        "--known-only", action="store_true", help="exclude NULL incomes before counting"
    )
    args = parser.parse_args()
    query, columns, rows, plan = investigate(args.year, args.known_only)
    print(f"DuckDB {duckdb.__version__} | year = {args.year}")
    print(query)
    print(" | ".join(columns))
    for row in rows:
        print(" | ".join("NULL" if value is None else str(value) for value in row))
    print(plan)


if __name__ == "__main__":
    main()
