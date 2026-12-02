
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 11: DATA CLEANING READINESS ASSESSMENT
-- ============================================================

-- 1. MISSING VALUE SUMMARY FOR IMPORTANT COLUMNS

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_value,

    COUNT(*) FILTER (
        WHERE "loan_amount" IS NULL
    ) AS missing_loan_amount,

    COUNT(*) FILTER (
        WHERE "LTV" IS NULL
    ) AS missing_reported_ltv,

    COUNT(*) FILTER (
        WHERE "Credit_Score" IS NULL
    ) AS missing_credit_score,

    COUNT(*) FILTER (
        WHERE "dtir1" IS NULL
    ) AS missing_dti,

    COUNT(*) FILTER (
        WHERE "rate_of_interest" IS NULL
    ) AS missing_interest_rate

FROM raw.raw_loans;


-- 2. MISSINGNESS PERCENTAGE BY COLUMN

SELECT
    v.column_name,

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE v.is_missing
    ) AS missing_records,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE v.is_missing
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS missing_percentage

FROM raw.raw_loans r

CROSS JOIN LATERAL (
    VALUES
        ('income', r."income" IS NULL),
        ('property_value', r."property_value" IS NULL),
        ('loan_amount', r."loan_amount" IS NULL),
        ('LTV', r."LTV" IS NULL),
        ('Credit_Score', r."Credit_Score" IS NULL),
        ('dtir1', r."dtir1" IS NULL),
        ('rate_of_interest', r."rate_of_interest" IS NULL)
) AS v(column_name, is_missing)

GROUP BY v.column_name
ORDER BY missing_records DESC;


-- 3. MISSING INCOME BY LOAN STATUS

SELECT
    "Status",

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    COUNT(*) FILTER (
        WHERE "income" IS NOT NULL
    ) AS available_income,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "income" IS NULL
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS missing_income_percentage

FROM raw.raw_loans

GROUP BY "Status"
ORDER BY "Status";


-- 4. INVESTIGATE WHY CALCULATED LTV IS MISSING

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "loan_amount" IS NULL
    ) AS missing_loan_amount,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_value,

    COUNT(*) FILTER (
        WHERE "loan_amount" IS NULL
           OR "property_value" IS NULL
    ) AS missing_either_input,

    COUNT(*) FILTER (
        WHERE "property_value" = 0
    ) AS zero_property_value,

    COUNT(*) FILTER (
        WHERE "loan_amount" IS NOT NULL
          AND "property_value" IS NOT NULL
          AND "property_value" <> 0
    ) AS calculable_ltv_records

FROM raw.raw_loans;


-- 5. REPORTED VS CALCULATED LTV RECONCILIATION

SELECT

    COUNT(*) AS comparable_records,

    COUNT(*) FILTER (
        WHERE ABS(ltv_difference) <= 0.10
    ) AS matching_ltv,

    COUNT(*) FILTER (
        WHERE ABS(ltv_difference) > 0.10
    ) AS mismatched_ltv,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE ABS(ltv_difference) > 0.10
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS mismatch_percentage

FROM analysis.loan_analytics_base

WHERE calculated_ltv IS NOT NULL
  AND "LTV" IS NOT NULL;


-- 6. INCOME DISTRIBUTION BY LOAN STATUS

SELECT
    "Status",

    COUNT("income") AS available_income_records,

    ROUND(AVG("income"), 2) AS average_income,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY "income")::NUMERIC,
        2
    ) AS median_income,

    MIN("income") AS minimum_income,

    MAX("income") AS maximum_income

FROM raw.raw_loans

GROUP BY "Status"
ORDER BY "Status";


-- 7. FINAL CLEANING READINESS SUMMARY

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS income_records_to_investigate,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS property_records_to_investigate,

    COUNT(*) FILTER (
        WHERE "Credit_Score" IS NULL
    ) AS credit_score_records_to_investigate,

    COUNT(*) FILTER (
        WHERE anomaly_count > 0
    ) AS flagged_anomaly_records

FROM analysis.loan_analytics_base;


-- ============================================================
-- END OF CLEANING READINESS ASSESSMENT
-- ============================================================
