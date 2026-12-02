
from pathlib import Path
import pandas as pd
import numpy as np

# ============================================================
# MORTGAGE PORTFOLIO & CREDIT RISK ANALYTICS
# MODULE: DATA AUDIT AND PROFILING
# ============================================================

# Resolve paths relative to the project directory
PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATA_PATH = PROJECT_ROOT / "data" / "raw" / "Loan_Default.csv"
REPORT_DIR = PROJECT_ROOT / "reports" / "audit"

REPORT_DIR.mkdir(parents=True, exist_ok=True)


# ============================================================
# 1. LOAD DATA
# ============================================================

print("\n" + "=" * 65)
print("       MORTGAGE DATA - DATA QUALITY AUDIT")
print("=" * 65)

if not DATA_PATH.exists():
    raise FileNotFoundError(
        f"Dataset not found at: {DATA_PATH}"
    )

df = pd.read_csv(DATA_PATH, low_memory=False)

print("\n[1] DATASET OVERVIEW")
print("-" * 45)

print(f"Total records       : {df.shape[0]:,}")
print(f"Total columns       : {df.shape[1]:,}")
print(
    f"Memory usage        : "
    f"{df.memory_usage(deep=True).sum() / (1024**2):.2f} MB"
)
print(f"Duplicate rows      : {df.duplicated().sum():,}")


# ============================================================
# 2. COLUMN STRUCTURE AND DATA TYPES
# ============================================================

print("\n[2] COLUMN STRUCTURE")
print("-" * 45)

column_profile = pd.DataFrame({
    "column_name": df.columns,
    "data_type": df.dtypes.astype(str).values,
    "non_null_count": df.notna().sum().values,
    "missing_count": df.isna().sum().values,
    "unique_values": df.nunique(dropna=True).values
})

column_profile["missing_percentage"] = (
    column_profile["missing_count"] / len(df) * 100
).round(2)

print(column_profile.to_string(index=False))

column_profile.to_csv(
    REPORT_DIR / "column_profile.csv",
    index=False
)


# ============================================================
# 3. MISSING VALUE ANALYSIS
# ============================================================

print("\n[3] MISSING VALUE ANALYSIS")
print("-" * 45)

missing_report = pd.DataFrame({
    "column_name": df.columns,
    "missing_count": df.isna().sum().values,
    "missing_percentage": (
        df.isna().mean().values * 100
    ).round(2)
})

missing_report = missing_report.sort_values(
    "missing_percentage",
    ascending=False
)

print(
    missing_report[
        missing_report["missing_count"] > 0
    ].to_string(index=False)
)

missing_report.to_csv(
    REPORT_DIR / "missing_values.csv",
    index=False
)


# ============================================================
# 4. DUPLICATE AND PRIMARY KEY VALIDATION
# ============================================================

print("\n[4] DUPLICATE AND KEY VALIDATION")
print("-" * 45)

duplicate_rows = df.duplicated().sum()
missing_ids = df["ID"].isna().sum()
unique_ids = df["ID"].nunique(dropna=True)
duplicate_ids = df["ID"].duplicated().sum()

print(f"Duplicate complete rows : {duplicate_rows:,}")
print(f"Missing loan IDs         : {missing_ids:,}")
print(f"Unique loan IDs          : {unique_ids:,}")
print(f"Duplicate loan IDs       : {duplicate_ids:,}")

if missing_ids == 0 and duplicate_ids == 0:
    print("PRIMARY KEY CHECK: PASS")
else:
    print("PRIMARY KEY CHECK: INVESTIGATION REQUIRED")


# ============================================================
# 5. TARGET VARIABLE ANALYSIS
# ============================================================

print("\n[5] TARGET VARIABLE ANALYSIS")
print("-" * 45)

if "Status" in df.columns:

    status_counts = df["Status"].value_counts(
        dropna=False
    ).rename_axis("status").reset_index(name="record_count")

    status_counts["percentage"] = (
        status_counts["record_count"] / len(df) * 100
    ).round(2)

    print(status_counts.to_string(index=False))

    unexpected_status = df.loc[
        df["Status"].notna()
        & ~df["Status"].isin([0, 1]),
        "Status"
    ].unique()

    print("\nUnexpected target values:", unexpected_status)

    status_counts.to_csv(
        REPORT_DIR / "target_distribution.csv",
        index=False
    )

else:
    print("WARNING: Status column not found.")


# ============================================================
# 6. NUMERICAL COLUMN ANALYSIS
# ============================================================

print("\n[6] NUMERICAL COLUMN ANALYSIS")
print("-" * 45)

numeric_df = df.select_dtypes(include=np.number)

numeric_summary = numeric_df.describe().T.round(2)

numeric_summary["missing_count"] = (
    numeric_df.isna().sum()
)

numeric_summary["missing_percentage"] = (
    numeric_df.isna().mean() * 100
).round(2)

print(numeric_summary.to_string())

numeric_summary.to_csv(
    REPORT_DIR / "numerical_summary.csv"
)


# ============================================================
# 7. CATEGORICAL COLUMN ANALYSIS
# ============================================================

print("\n[7] CATEGORICAL COLUMN ANALYSIS")
print("-" * 45)

categorical_columns = df.select_dtypes(
    include=["object", "category"]
).columns

category_reports = []

for column in categorical_columns:

    print(f"\nColumn: {column}")
    print("Unique values:", df[column].nunique(dropna=True))

    distribution = df[column].value_counts(
        dropna=False
    )

    for value, count in distribution.items():

        percentage = count / len(df) * 100

        category_reports.append({
            "column_name": column,
            "category": str(value),
            "record_count": count,
            "percentage": round(percentage, 2)
        })

        print(
            f"  {str(value):30} "
            f"{count:>10,} "
            f"({percentage:.2f}%)"
        )

category_report = pd.DataFrame(category_reports)

category_report.to_csv(
    REPORT_DIR / "categorical_distributions.csv",
    index=False
)


# ============================================================
# 8. NUMERICAL RANGE AND ANOMALY SCREENING
# ============================================================

print("\n[8] NUMERICAL RANGE SCREENING")
print("-" * 45)

range_reports = []

for column in numeric_df.columns:

    series = numeric_df[column].dropna()

    if series.empty:
        continue

    q1 = series.quantile(0.25)
    q3 = series.quantile(0.75)
    iqr = q3 - q1

    lower_bound = q1 - 1.5 * iqr
    upper_bound = q3 + 1.5 * iqr

    outlier_count = (
        (series < lower_bound) |
        (series > upper_bound)
    ).sum()

    negative_count = (series < 0).sum()

    range_reports.append({
        "column_name": column,
        "minimum": series.min(),
        "maximum": series.max(),
        "negative_count": negative_count,
        "iqr_outlier_count": outlier_count,
        "iqr_outlier_percentage": round(
            outlier_count / len(series) * 100, 2
        )
    })

range_report = pd.DataFrame(range_reports)

print(range_report.to_string(index=False))

range_report.to_csv(
    REPORT_DIR / "numerical_range_checks.csv",
    index=False
)


# ============================================================
# 9. FINAL DATA QUALITY SUMMARY
# ============================================================

print("\n[9] FINAL AUDIT SUMMARY")
print("-" * 45)

total_missing = df.isna().sum().sum()
total_cells = df.shape[0] * df.shape[1]

print(f"Total records             : {len(df):,}")
print(f"Total columns             : {len(df.columns):,}")
print(f"Total missing cells       : {total_missing:,}")
print(
    f"Overall missing percentage: "
    f"{total_missing / total_cells * 100:.2f}%"
)
print(f"Duplicate records         : {duplicate_rows:,}")
print(f"Unique loan IDs           : {unique_ids:,}")
print(f"Duplicate loan IDs        : {duplicate_ids:,}")

print("\nAudit reports saved at:")
print(REPORT_DIR)

print("\n" + "=" * 65)
print("             DATA AUDIT COMPLETED")
print("=" * 65)
