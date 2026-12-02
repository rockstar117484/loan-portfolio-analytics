
import os
import pandas as pd
import matplotlib.pyplot as plt

# --------------------------------------------------
# 1. Load data
# --------------------------------------------------

INPUT_FILE = "data/raw/Loan_Default.csv"
OUTPUT_DIR = "reports/portfolio_eda"

os.makedirs(OUTPUT_DIR, exist_ok=True)

df = pd.read_csv(INPUT_FILE)

print("=" * 55)
print("LOAN PORTFOLIO - EXPLORATORY DATA ANALYSIS")
print("=" * 55)

print(f"\nTotal records: {len(df):,}")
print(f"Total columns: {len(df.columns)}")

# --------------------------------------------------
# 2. Feature preparation
# --------------------------------------------------

df["calculated_ltv"] = (
    df["loan_amount"] / df["property_value"] * 100
)

df["loan_to_income"] = (
    df["loan_amount"] / df["income"]
)

# Remove infinite values from derived metrics
df.replace([float("inf"), float("-inf")], pd.NA, inplace=True)

# --------------------------------------------------
# 3. Portfolio summary
# --------------------------------------------------

summary = pd.DataFrame({
    "Metric": [
        "Total loans",
        "Total loan amount",
        "Average loan amount",
        "Median loan amount",
        "Average borrower income",
        "Average property value",
        "Average calculated LTV",
        "Average loan-to-income multiple",
        "Status 0 records",
        "Status 1 records"
    ],
    "Value": [
        len(df),
        df["loan_amount"].sum(),
        df["loan_amount"].mean(),
        df["loan_amount"].median(),
        df["income"].mean(),
        df["property_value"].mean(),
        df["calculated_ltv"].mean(),
        df["loan_to_income"].mean(),
        (df["Status"] == 0).sum(),
        (df["Status"] == 1).sum()
    ]
})

summary.to_csv(
    f"{OUTPUT_DIR}/portfolio_summary.csv",
    index=False
)

print("\nPORTFOLIO SUMMARY")
print(summary.to_string(index=False))

# --------------------------------------------------
# 4. Status distribution
# --------------------------------------------------

status_counts = df["Status"].value_counts().sort_index()

plt.figure(figsize=(7, 5))
status_counts.plot(kind="bar")
plt.title("Loan Records by Status")
plt.xlabel("Status")
plt.ylabel("Number of Records")
plt.xticks(rotation=0)
plt.tight_layout()
plt.savefig(f"{OUTPUT_DIR}/status_distribution.png", dpi=200)
plt.close()

# --------------------------------------------------
# 5. Loan amount distribution
# --------------------------------------------------

loan_amounts = df["loan_amount"].dropna()

plt.figure(figsize=(8, 5))
plt.hist(loan_amounts, bins=50)
plt.title("Distribution of Loan Amounts")
plt.xlabel("Loan Amount")
plt.ylabel("Number of Loans")
plt.tight_layout()
plt.savefig(f"{OUTPUT_DIR}/loan_amount_distribution.png", dpi=200)
plt.close()

# --------------------------------------------------
# 6. Loan purpose analysis
# --------------------------------------------------

purpose_counts = (
    df["loan_purpose"]
    .fillna("Missing")
    .value_counts()
)

purpose_counts.to_csv(
    f"{OUTPUT_DIR}/loan_purpose_counts.csv",
    header=["Number of Loans"]
)

plt.figure(figsize=(8, 5))
purpose_counts.plot(kind="bar")
plt.title("Loan Portfolio by Purpose")
plt.xlabel("Loan Purpose")
plt.ylabel("Number of Loans")
plt.xticks(rotation=30, ha="right")
plt.tight_layout()
plt.savefig(f"{OUTPUT_DIR}/loan_purpose.png", dpi=200)
plt.close()

# --------------------------------------------------
# 7. Loan type analysis
# --------------------------------------------------

type_counts = (
    df["loan_type"]
    .fillna("Missing")
    .value_counts()
)

type_counts.to_csv(
    f"{OUTPUT_DIR}/loan_type_counts.csv",
    header=["Number of Loans"]
)

plt.figure(figsize=(7, 5))
type_counts.plot(kind="bar")
plt.title("Loan Portfolio by Loan Type")
plt.xlabel("Loan Type")
plt.ylabel("Number of Loans")
plt.xticks(rotation=0)
plt.tight_layout()
plt.savefig(f"{OUTPUT_DIR}/loan_type.png", dpi=200)
plt.close()

# --------------------------------------------------
# 8. LTV distribution
# Clip only for visualization to reduce extreme values.
# Original calculated values remain unchanged.
# --------------------------------------------------

ltv = df["calculated_ltv"].dropna()
ltv_for_plot = ltv[
    ltv <= ltv.quantile(0.99)
]

plt.figure(figsize=(8, 5))
plt.hist(ltv_for_plot, bins=50)
plt.title("Calculated Loan-to-Value (LTV) Distribution")
plt.xlabel("Calculated LTV (%)")
plt.ylabel("Number of Loans")
plt.tight_layout()
plt.savefig(f"{OUTPUT_DIR}/ltv_distribution.png", dpi=200)
plt.close()

# --------------------------------------------------
# 9. Status distribution across loan types
# --------------------------------------------------

status_by_type = pd.crosstab(
    df["loan_type"],
    df["Status"],
    normalize="index"
) * 100

status_by_type.to_csv(
    f"{OUTPUT_DIR}/status_by_loan_type.csv"
)

print("\nSTATUS DISTRIBUTION BY LOAN TYPE (%)")
print(status_by_type.round(2).to_string())

# --------------------------------------------------
# 10. Missing-value report
# --------------------------------------------------

missing = pd.DataFrame({
    "Missing Count": df.isnull().sum(),
    "Missing Percentage": df.isnull().mean() * 100
}).sort_values("Missing Percentage", ascending=False)

missing.to_csv(
    f"{OUTPUT_DIR}/missing_value_summary.csv"
)

# --------------------------------------------------
# 11. Completion
# --------------------------------------------------

print("\nEDA completed successfully.")
print(f"All outputs saved in: {OUTPUT_DIR}")
print("\nGenerated charts:")
for filename in [
    "status_distribution.png",
    "loan_amount_distribution.png",
    "loan_purpose.png",
    "loan_type.png",
    "ltv_distribution.png"
]:
    print(f"- {filename}")
