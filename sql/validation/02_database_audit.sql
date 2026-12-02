
-- ============================================================
-- MORTGAGE PORTFOLIO ANALYTICS
-- STEP 06: POST-IMPORT DATABASE AUDIT
-- ============================================================

-- 1. TOTAL RECORDS
SELECT
    COUNT(*) AS total_records
FROM raw.raw_loans;


-- 2. UNIQUE LOAN IDS
SELECT
    COUNT(DISTINCT "ID") AS unique_loan_ids
FROM raw.raw_loans;


-- 3. DUPLICATE LOAN IDS
SELECT
    COUNT(*) - COUNT(DISTINCT "ID") AS duplicate_ids
FROM raw.raw_loans;


-- 4. MISSING VALUES BY COLUMN
SELECT
    column_name,
    COUNT(*) AS missing_records
FROM raw.raw_loans
CROSS JOIN LATERAL (
    VALUES
        ('year', "year" IS NULL),
        ('loan_limit', "loan_limit" IS NULL),
        ('Gender', "Gender" IS NULL),
        ('approv_in_adv', "approv_in_adv" IS NULL),
        ('loan_type', "loan_type" IS NULL),
        ('loan_purpose', "loan_purpose" IS NULL),
        ('Credit_Worthiness', "Credit_Worthiness" IS NULL),
        ('open_credit', "open_credit" IS NULL),
        ('business_or_commercial', "business_or_commercial" IS NULL),
        ('loan_amount', "loan_amount" IS NULL),
        ('rate_of_interest', "rate_of_interest" IS NULL),
        ('Interest_rate_spread', "Interest_rate_spread" IS NULL),
        ('Upfront_charges', "Upfront_charges" IS NULL),
        ('term', "term" IS NULL),
        ('Neg_ammortization', "Neg_ammortization" IS NULL),
        ('interest_only', "interest_only" IS NULL),
        ('lump_sum_payment', "lump_sum_payment" IS NULL),
        ('property_value', "property_value" IS NULL),
        ('construction_type', "construction_type" IS NULL),
        ('occupancy_type', "occupancy_type" IS NULL),
        ('Secured_by', "Secured_by" IS NULL),
        ('total_units', "total_units" IS NULL),
        ('income', "income" IS NULL),
        ('credit_type', "credit_type" IS NULL),
        ('Credit_Score', "Credit_Score" IS NULL),
        ('co-applicant_credit_type', "co-applicant_credit_type" IS NULL),
        ('age', "age" IS NULL),
        ('submission_of_application', "submission_of_application" IS NULL),
        ('LTV', "LTV" IS NULL),
        ('Region', "Region" IS NULL),
        ('Security_Type', "Security_Type" IS NULL),
        ('Status', "Status" IS NULL),
        ('dtir1', "dtir1" IS NULL)
) AS missing(column_name, is_missing)
WHERE is_missing = TRUE
GROUP BY column_name
ORDER BY missing_records DESC;


-- 5. LOAN STATUS DISTRIBUTION
SELECT
    "Status",
    COUNT(*) AS loan_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 6. LOAN AMOUNT STATISTICS
SELECT
    COUNT("loan_amount") AS valid_loan_amounts,
    ROUND(MIN("loan_amount"), 2) AS minimum_loan,
    ROUND(AVG("loan_amount"), 2) AS average_loan,
    ROUND(MAX("loan_amount"), 2) AS maximum_loan
FROM raw.raw_loans;


-- 7. DUPLICATE RECORD CHECK
SELECT
    "ID",
    COUNT(*) AS occurrences
FROM raw.raw_loans
GROUP BY "ID"
HAVING COUNT(*) > 1
LIMIT 10;


-- 8. FINAL AUDIT SUMMARY
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT "ID") AS unique_ids,
    COUNT(*) - COUNT(DISTINCT "ID") AS duplicate_ids,
    COUNT(*) FILTER (WHERE "Status" IS NULL) AS missing_status,
    COUNT(*) FILTER (WHERE "loan_amount" IS NULL) AS missing_loan_amount,
    COUNT(*) FILTER (WHERE "income" IS NULL) AS missing_income
FROM raw.raw_loans;
