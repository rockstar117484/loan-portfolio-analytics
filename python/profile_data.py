import pandas as pd

# Load dataset
file_path = "data/raw/Loan_Default.csv"
df = pd.read_csv(file_path)

# 1. Basic information
print("\n========== DATASET OVERVIEW ==========")
print("Total Records:", df.shape[0])
print("Total Columns:", df.shape[1])

# 2. Column names
print("\n========== COLUMN NAMES ==========")
print(df.columns.tolist())

# 3. Data types
print("\n========== DATA TYPES ==========")
print(df.dtypes)

# 4. Missing values
print("\n========== MISSING VALUES ==========")
missing = df.isnull().sum()
print(missing[missing > 0].sort_values(ascending=False))

# 5. Duplicate records
print("\n========== DUPLICATE CHECK ==========")
print("Duplicate Rows:", df.duplicated().sum())
print("Duplicate Loan IDs:", df["ID"].duplicated().sum())

# 6. Target variable
print("\n========== LOAN STATUS DISTRIBUTION ==========")
print(df["Status"].value_counts(dropna=False))

# 7. Numerical statistics
print("\n========== NUMERICAL SUMMARY ==========")
print(df.describe().round(2))

# 8. Categorical statistics
print("\n========== CATEGORICAL SUMMARY ==========")
print(df.describe(include="object"))

print("\n========== PROFILING COMPLETED ==========")