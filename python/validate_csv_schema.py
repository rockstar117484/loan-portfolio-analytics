
import csv
import subprocess
from pathlib import Path

# ============================================================
# MORTGAGE ANALYTICS - CSV TO POSTGRESQL SCHEMA VALIDATION
# ============================================================

PROJECT_ROOT = Path(__file__).resolve().parent.parent
CSV_PATH = PROJECT_ROOT / "data" / "raw" / "Loan_Default.csv"

CONTAINER = "mortgage-postgres"
DATABASE = "loan_analytics"
DB_USER = "analyst"
SCHEMA = "raw"
TABLE = "raw_loans"


def get_csv_headers():
    """Read CSV headers without loading the entire dataset."""

    with open(CSV_PATH, "r", encoding="utf-8-sig", newline="") as file:
        reader = csv.reader(file)
        return next(reader)


def get_database_columns():
    """Retrieve PostgreSQL table columns in their physical order."""

    query = f"""
        SELECT column_name
        FROM information_schema.columns
        WHERE table_schema = '{SCHEMA}'
          AND table_name = '{TABLE}'
        ORDER BY ordinal_position;
    """

    command = [
        "docker", "exec",
        CONTAINER,
        "psql",
        "-U", DB_USER,
        "-d", DATABASE,
        "-A", "-t",
        "-c", query
    ]

    result = subprocess.run(
        command,
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        raise RuntimeError(result.stderr)

    return [
        line.strip()
        for line in result.stdout.splitlines()
        if line.strip()
    ]


def main():

    print("\n" + "=" * 60)
    print("       CSV AND POSTGRESQL SCHEMA VALIDATION")
    print("=" * 60)

    if not CSV_PATH.exists():
        raise FileNotFoundError(
            f"CSV file not found: {CSV_PATH}"
        )

    csv_columns = get_csv_headers()
    db_columns = get_database_columns()

    print(f"\nCSV column count      : {len(csv_columns)}")
    print(f"Database column count : {len(db_columns)}")

    print("\nChecking column names and order...")

    if csv_columns == db_columns:

        print("\nSCHEMA VALIDATION: PASSED")
        print("All column names and positions match.")

    else:

        print("\nSCHEMA VALIDATION: FAILED")

        if len(csv_columns) != len(db_columns):
            print("\nColumn count mismatch.")

        for index in range(max(len(csv_columns), len(db_columns))):

            csv_name = (
                csv_columns[index]
                if index < len(csv_columns)
                else "<MISSING>"
            )

            db_name = (
                db_columns[index]
                if index < len(db_columns)
                else "<MISSING>"
            )

            if csv_name != db_name:
                print(
                    f"Position {index + 1}: "
                    f"CSV={csv_name!r}, "
                    f"Database={db_name!r}"
                )

        raise SystemExit(
            "\nFix the column mismatch before importing."
        )

    print("\n" + "=" * 60)
    print("             VALIDATION COMPLETED")
    print("=" * 60)


if __name__ == "__main__":
    main()
