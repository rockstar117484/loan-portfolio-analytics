
"""
============================================================
MORTGAGE CREDIT RISK ANALYTICS
STEP 22: STATISTICAL HYPOTHESIS TESTING

Dataset: 148,670 mortgage records
Source: PostgreSQL analytical risk segmentation table

Tests:
1. Mann-Whitney U
2. Chi-square independence
3. Rank-biserial effect size
4. Cramer's V
5. Benjamini-Hochberg FDR correction
============================================================
"""

import os
import numpy as np
import pandas as pd

from scipy.stats import mannwhitneyu, chi2_contingency


# ------------------------------------------------------------
# 1. CONFIGURATION
# ------------------------------------------------------------

INPUT_FILE = "data/processed/hypothesis_testing_data.csv"
OUTPUT_DIR = "reports/statistical_analysis"

ALPHA = 0.05

os.makedirs(OUTPUT_DIR, exist_ok=True)


# ------------------------------------------------------------
# 2. LOAD DATA
# ------------------------------------------------------------

df = pd.read_csv(INPUT_FILE)

print("=" * 65)
print("MORTGAGE PORTFOLIO STATISTICAL ANALYSIS")
print("=" * 65)

print("\nDataset shape:", df.shape)

print("\nStatus distribution:")
print(df["Status"].value_counts(dropna=False))


# ------------------------------------------------------------
# 3. PREPARE STATUS GROUPS
# ------------------------------------------------------------

df["Status"] = pd.to_numeric(df["Status"], errors="coerce")

df = df.dropna(subset=["Status"])

groups = sorted(df["Status"].unique())

if len(groups) != 2:
    raise ValueError(
        f"Expected exactly 2 Status groups, found: {groups}"
    )

group_0 = groups[0]
group_1 = groups[1]

print(f"\nComparing Status {group_0} vs Status {group_1}")


# ------------------------------------------------------------
# 4. MANN-WHITNEY U TEST
# ------------------------------------------------------------

numeric_columns = [
    "loan_amount",
    "income_clean",
    "calculated_ltv_pct",
    "dtir1",
    "rate_of_interest"
]

numeric_results = []

for column in numeric_columns:

    temp = df[[column, "Status"]].copy()

    temp[column] = pd.to_numeric(
        temp[column], errors="coerce"
    )

    temp = temp.replace(
        [np.inf, -np.inf], np.nan
    ).dropna()

    a = temp.loc[temp["Status"] == group_0, column]
    b = temp.loc[temp["Status"] == group_1, column]

    if len(a) < 2 or len(b) < 2:
        continue

    result = mannwhitneyu(
        a,
        b,
        alternative="two-sided",
        method="asymptotic"
    )

    # Rank-biserial correlation.
    # Positive value means higher ranks tend to occur in group 1.
    rank_biserial = (
        2 * result.statistic / (len(a) * len(b))
    ) - 1

    numeric_results.append({

        "variable": column,

        "status_0_count": len(a),

        "status_1_count": len(b),

        "status_0_median": a.median(),

        "status_1_median": b.median(),

        "status_0_mean": a.mean(),

        "status_1_mean": b.mean(),

        "median_difference": b.median() - a.median(),

        "U_statistic": result.statistic,

        "p_value": result.pvalue,

        "rank_biserial_effect": rank_biserial

    })


numeric_results = pd.DataFrame(numeric_results)


# ------------------------------------------------------------
# 5. CHI-SQUARE TEST OF INDEPENDENCE
# ------------------------------------------------------------

categorical_columns = [
    "risk_category",
    "credit_score_band",
    "loan_purpose",
    "Region",
    "construction_type"
]

categorical_results = []

for column in categorical_columns:

    temp = df[[column, "Status"]].dropna()

    contingency = pd.crosstab(
        temp[column],
        temp["Status"]
    )

    if (
        contingency.shape[0] < 2
        or contingency.shape[1] < 2
    ):
        continue

    chi2, p_value, dof, expected = chi2_contingency(
        contingency,
        correction=False
    )

    n = contingency.to_numpy().sum()

    rows, cols = contingency.shape

    # Cramer's V
    cramers_v = np.sqrt(
        chi2 / (n * min(rows - 1, cols - 1))
    )

    categorical_results.append({

        "variable": column,

        "observations": n,

        "categories": rows,

        "chi_square": chi2,

        "degrees_of_freedom": dof,

        "p_value": p_value,

        "cramers_v": cramers_v,

        "minimum_expected_frequency": expected.min(),

        "expected_cells_below_5": (
            expected < 5
        ).sum()

    })


categorical_results = pd.DataFrame(
    categorical_results
)


# ------------------------------------------------------------
# 6. BENJAMINI-HOCHBERG FDR CORRECTION
# ------------------------------------------------------------

def benjamini_hochberg(p_values):

    p_values = np.asarray(p_values, dtype=float)

    n = len(p_values)

    order = np.argsort(p_values)

    sorted_p = p_values[order]

    adjusted = (
        sorted_p * n /
        np.arange(1, n + 1)
    )

    adjusted = np.minimum.accumulate(
        adjusted[::-1]
    )[::-1]

    adjusted = np.clip(adjusted, 0, 1)

    final = np.empty(n)

    final[order] = adjusted

    return final


if not numeric_results.empty:

    numeric_results["adjusted_p_value"] = (
        benjamini_hochberg(
            numeric_results["p_value"]
        )
    )

    numeric_results["significant"] = (
        numeric_results["adjusted_p_value"] < ALPHA
    )


if not categorical_results.empty:

    categorical_results["adjusted_p_value"] = (
        benjamini_hochberg(
            categorical_results["p_value"]
        )
    )

    categorical_results["significant"] = (
        categorical_results["adjusted_p_value"] < ALPHA
    )


# ------------------------------------------------------------
# 7. SAVE RESULTS
# ------------------------------------------------------------

if not numeric_results.empty:

    numeric_results.to_csv(
        f"{OUTPUT_DIR}/numeric_hypothesis_tests.csv",
        index=False
    )

if not categorical_results.empty:

    categorical_results.to_csv(
        f"{OUTPUT_DIR}/categorical_hypothesis_tests.csv",
        index=False
    )


# ------------------------------------------------------------
# 8. PRINT NUMERIC RESULTS
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("MANN-WHITNEY U TEST RESULTS")
print("=" * 65)

if not numeric_results.empty:

    print(
        numeric_results[
            [
                "variable",
                "status_0_median",
                "status_1_median",
                "p_value",
                "adjusted_p_value",
                "rank_biserial_effect",
                "significant"
            ]
        ].to_string(index=False)
    )


# ------------------------------------------------------------
# 9. PRINT CATEGORICAL RESULTS
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("CHI-SQUARE TEST RESULTS")
print("=" * 65)

if not categorical_results.empty:

    print(
        categorical_results[
            [
                "variable",
                "chi_square",
                "degrees_of_freedom",
                "p_value",
                "adjusted_p_value",
                "cramers_v",
                "significant"
            ]
        ].to_string(index=False)
    )


# ------------------------------------------------------------
# 10. STATISTICAL INTERPRETATION
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("INTERPRETATION")
print("=" * 65)

print(f"\nSignificance threshold: {ALPHA}")

print(
    "\nStatistical significance does not imply "
    "causation or practical importance."
)

print(
    "\nMann-Whitney tests compare distributions, "
    "not necessarily means or medians."
)

print(
    "\nChi-square results indicate association, "
    "not causation."
)

if not categorical_results.empty:

    weak_cells = categorical_results[
        categorical_results["expected_cells_below_5"] > 0
    ]

    if not weak_cells.empty:

        print(
            "\nWARNING: Some categorical tests have "
            "expected cell frequencies below 5."
        )

        print(
            weak_cells["variable"].tolist()
        )

print("\n" + "=" * 65)
print("STEP 22 COMPLETED")
print("=" * 65)
