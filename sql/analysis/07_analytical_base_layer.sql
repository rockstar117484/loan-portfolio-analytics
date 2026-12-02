
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 10: ANALYTICAL BASE LAYER
-- ============================================================

CREATE SCHEMA IF NOT EXISTS analysis;


-- 1. CREATE REUSABLE ANALYTICAL VIEW
-- Preserve all original columns and records.
-- No imputation or deletion is performed.

CREATE OR REPLACE VIEW analysis.loan_analytics_base AS

SELECT
    r.*,

    -- Independently calculated LTV
    ROUND(
        100.0 * r."loan_amount" /
        NULLIF(r."property_value", 0),
        2
    ) AS calculated_ltv,

    -- Difference between reported and calculated LTV
    ROUND(
        r."LTV" -
        (
            100.0 * r."loan_amount" /
            NULLIF(r."property_value", 0)
        ),
        2
    ) AS ltv_difference,

    -- Missing income indicator
    CASE
        WHEN r."income" IS NULL THEN 1
        ELSE 0
    END AS income_missing_flag,

    -- Missing property value indicator
    CASE
        WHEN r."property_value" IS NULL THEN 1
        ELSE 0
    END AS property_value_missing_flag,

    -- Missing credit score indicator
    CASE
        WHEN r."Credit_Score" IS NULL THEN 1
        ELSE 0
    END AS credit_score_missing_flag,

    -- Carry forward anomaly classification
    a.high_ltv_flag,
    a.extreme_ltv_flag,
    a.high_dti_flag,
    a.zero_interest_flag,
    a.anomaly_count,
    a.anomaly_category

FROM raw.raw_loans r

LEFT JOIN analysis.loan_anomaly_flags a
    ON r."ID" = a."ID";


-- 2. VERIFY ANALYTICAL VIEW

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT "ID") AS unique_loan_ids
FROM analysis.loan_analytics_base;


-- 3. VERIFY MISSING DATA FLAGS

SELECT
    SUM(income_missing_flag) AS missing_income,
    SUM(property_value_missing_flag) AS missing_property_value,
    SUM(credit_score_missing_flag) AS missing_credit_score
FROM analysis.loan_analytics_base;


-- 4. INCOME MISSINGNESS BY LOAN STATUS

SELECT
    "Status",

    COUNT(*) AS total_loans,

    SUM(income_missing_flag) AS missing_income,

    ROUND(
        100.0 * SUM(income_missing_flag) /
        NULLIF(COUNT(*), 0),
        2
    ) AS missing_income_percentage

FROM analysis.loan_analytics_base

GROUP BY "Status"
ORDER BY "Status";


-- 5. REPORTED VS CALCULATED LTV SUMMARY

SELECT
    COUNT(*) AS comparable_records,

    ROUND(
        AVG("LTV"), 2
    ) AS average_reported_ltv,

    ROUND(
        AVG(calculated_ltv), 2
    ) AS average_calculated_ltv,

    ROUND(
        AVG(ABS(ltv_difference)), 2
    ) AS average_absolute_ltv_difference,

    ROUND(
        MAX(ABS(ltv_difference)), 2
    ) AS maximum_absolute_ltv_difference

FROM analysis.loan_analytics_base

WHERE calculated_ltv IS NOT NULL
  AND "LTV" IS NOT NULL;


-- 6. INVESTIGATE LTV DIFFERENCES

SELECT
    "ID",
    "loan_amount",
    "property_value",
    "LTV" AS reported_ltv,
    calculated_ltv,
    ltv_difference

FROM analysis.loan_analytics_base

WHERE calculated_ltv IS NOT NULL
  AND "LTV" IS NOT NULL

ORDER BY ABS(ltv_difference) DESC

LIMIT 20;


-- 7. ANOMALIES BY STATUS

SELECT
    "Status",

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE anomaly_count > 0
    ) AS flagged_loans,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE anomaly_count > 0
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS flagged_percentage

FROM analysis.loan_analytics_base

GROUP BY "Status"
ORDER BY "Status";


-- 8. FINAL ANALYTICAL BASE LAYER SUMMARY

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_loan_ids,

    COUNT(*) FILTER (
        WHERE income_missing_flag = 1
    ) AS missing_income_records,

    COUNT(*) FILTER (
        WHERE anomaly_count > 0
    ) AS flagged_records,

    COUNT(*) FILTER (
        WHERE calculated_ltv IS NOT NULL
    ) AS records_with_calculated_ltv

FROM analysis.loan_analytics_base;


-- ============================================================
-- END OF ANALYTICAL BASE LAYER
-- ============================================================
