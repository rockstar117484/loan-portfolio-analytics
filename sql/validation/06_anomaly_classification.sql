
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 9: ANOMALY CLASSIFICATION
-- ============================================================

CREATE SCHEMA IF NOT EXISTS analysis;


-- 1. CREATE LOAN-LEVEL ANOMALY CLASSIFICATION VIEW

CREATE OR REPLACE VIEW analysis.loan_anomaly_flags AS

SELECT
    "ID",
    "Status",
    "loan_amount",
    "property_value",
    "LTV",
    "dtir1",
    "rate_of_interest",
    "Credit_Score",

    -- High LTV flag
    CASE
        WHEN "LTV" > 100 THEN 1
        ELSE 0
    END AS high_ltv_flag,

    -- Extreme LTV flag
    CASE
        WHEN "LTV" > 150 THEN 1
        ELSE 0
    END AS extreme_ltv_flag,

    -- High DTI flag
    CASE
        WHEN "dtir1" > 50 THEN 1
        ELSE 0
    END AS high_dti_flag,

    -- Zero interest rate flag
    CASE
        WHEN "rate_of_interest" = 0 THEN 1
        ELSE 0
    END AS zero_interest_flag,

    -- Multiple anomaly count
    (
        CASE WHEN "LTV" > 100 THEN 1 ELSE 0 END
        +
        CASE WHEN "dtir1" > 50 THEN 1 ELSE 0 END
        +
        CASE WHEN "rate_of_interest" = 0 THEN 1 ELSE 0 END
    ) AS anomaly_count,

    -- Anomaly classification
    CASE
        WHEN "LTV" > 150 AND "dtir1" > 50
            THEN 'Multiple High-Risk Indicators'

        WHEN "LTV" > 150
            THEN 'Extreme LTV'

        WHEN "LTV" > 100 AND "dtir1" > 50
            THEN 'High LTV and High DTI'

        WHEN "LTV" > 100
            THEN 'High LTV'

        WHEN "dtir1" > 50
            THEN 'High DTI'

        WHEN "rate_of_interest" = 0
            THEN 'Zero Interest Rate'

        ELSE 'No Flagged Anomaly'
    END AS anomaly_category

FROM raw.raw_loans;


-- 2. VERIFY VIEW CREATION

SELECT
    table_schema,
    table_name
FROM information_schema.views
WHERE table_schema = 'analysis'
  AND table_name = 'loan_anomaly_flags';


-- 3. ANOMALY CATEGORY DISTRIBUTION

SELECT
    anomaly_category,
    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (),
        2
    ) AS percentage

FROM analysis.loan_anomaly_flags

GROUP BY anomaly_category
ORDER BY loan_count DESC;


-- 4. ANOMALY DISTRIBUTION BY LOAN STATUS

SELECT
    "Status",
    anomaly_category,
    COUNT(*) AS loan_count

FROM analysis.loan_anomaly_flags

GROUP BY
    "Status",
    anomaly_category

ORDER BY
    "Status",
    loan_count DESC;


-- 5. MULTIPLE ANOMALY ANALYSIS

SELECT
    anomaly_count,
    COUNT(*) AS loan_count

FROM analysis.loan_anomaly_flags

GROUP BY anomaly_count
ORDER BY anomaly_count;


-- 6. FINAL CONSISTENT ANOMALY SUMMARY

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE anomaly_count > 0
    ) AS flagged_records,

    COUNT(*) FILTER (
        WHERE anomaly_count = 0
    ) AS unflagged_records,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE anomaly_count > 0
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS flagged_percentage

FROM analysis.loan_anomaly_flags;


-- ============================================================
-- END OF ANOMALY CLASSIFICATION
-- ============================================================
