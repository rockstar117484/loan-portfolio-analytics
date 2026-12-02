
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 14: CLEANING STAGING LAYER
-- ============================================================

-- 1. Create dedicated cleaning schema

CREATE SCHEMA IF NOT EXISTS cleaning;


-- 2. Create staging view
-- Raw data remains completely untouched.

CREATE OR REPLACE VIEW cleaning.loan_quality_stage AS

SELECT
    r.*,

    -- Missingness flags

    CASE
        WHEN r."income" IS NULL THEN 1
        ELSE 0
    END AS income_missing_flag,

    CASE
        WHEN r."property_value" IS NULL THEN 1
        ELSE 0
    END AS property_missing_flag,

    -- Zero income is not automatically treated as missing

    CASE
        WHEN r."income" = 0 THEN 1
        ELSE 0
    END AS zero_income_flag,

    -- Count missing financial fields

    (
        CASE WHEN r."income" IS NULL THEN 1 ELSE 0 END
        +
        CASE WHEN r."property_value" IS NULL THEN 1 ELSE 0 END
    ) AS missing_financial_fields_count,

    -- Calculate LTV independently

    CASE
        WHEN r."property_value" > 0
             AND r."loan_amount" > 0
        THEN ROUND(
            (r."loan_amount" / r."property_value") * 100,
            2
        )
        ELSE NULL
    END AS calculated_ltv,

    -- LTV calculation availability

    CASE
        WHEN r."property_value" > 0
             AND r."loan_amount" > 0
        THEN 1
        ELSE 0
    END AS ltv_calculation_available_flag,

    -- Financial data review flag

    CASE
        WHEN r."income" IS NULL
          OR r."income" = 0
          OR r."property_value" IS NULL
        THEN 1
        ELSE 0
    END AS financial_review_flag,

    -- Review classification

    CASE
        WHEN r."income" IS NULL
             AND r."property_value" IS NULL
            THEN 'BOTH_FINANCIAL_FIELDS_MISSING'

        WHEN r."income" IS NULL
            THEN 'INCOME_MISSING'

        WHEN r."income" = 0
            THEN 'ZERO_INCOME'

        WHEN r."property_value" IS NULL
            THEN 'PROPERTY_VALUE_MISSING'

        ELSE 'NO_MISSING_FINANCIAL_FIELDS'
    END AS financial_review_category

FROM raw.raw_loans r;


-- 3. Verify total records

SELECT
    COUNT(*) AS staging_records,
    COUNT(DISTINCT "ID") AS unique_loan_ids
FROM cleaning.loan_quality_stage;


-- 4. Missingness flag summary

SELECT
    COUNT(*) AS total_records,

    SUM(income_missing_flag)
        AS missing_income_records,

    SUM(property_missing_flag)
        AS missing_property_records,

    SUM(zero_income_flag)
        AS zero_income_records,

    SUM(financial_review_flag)
        AS records_requiring_review,

    SUM(ltv_calculation_available_flag)
        AS records_with_calculated_ltv

FROM cleaning.loan_quality_stage;


-- 5. Review category distribution

SELECT
    financial_review_category,

    COUNT(*) AS record_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (),
        2
    ) AS percentage

FROM cleaning.loan_quality_stage

GROUP BY financial_review_category

ORDER BY record_count DESC;


-- 6. Review distribution by loan status

SELECT
    "Status",

    COUNT(*) AS total_loans,

    SUM(financial_review_flag)
        AS loans_requiring_review,

    ROUND(
        100.0 * SUM(financial_review_flag) / COUNT(*),
        2
    ) AS review_percentage

FROM cleaning.loan_quality_stage

GROUP BY "Status"

ORDER BY "Status";


-- 7. LTV calculation summary

SELECT
    COUNT(calculated_ltv) AS calculated_ltv_records,

    ROUND(AVG(calculated_ltv), 2)
        AS average_calculated_ltv,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY calculated_ltv
        )::NUMERIC,
        2
    ) AS median_calculated_ltv,

    ROUND(
        PERCENTILE_CONT(0.95)
        WITHIN GROUP (
            ORDER BY calculated_ltv
        )::NUMERIC,
        2
    ) AS p95_calculated_ltv

FROM cleaning.loan_quality_stage;


-- 8. Check raw and staging record consistency

SELECT
    (SELECT COUNT(*) FROM raw.raw_loans)
        AS raw_records,

    (SELECT COUNT(*) FROM cleaning.loan_quality_stage)
        AS staging_records,

    CASE
        WHEN
            (SELECT COUNT(*) FROM raw.raw_loans)
            =
            (SELECT COUNT(*) FROM cleaning.loan_quality_stage)
        THEN 'PASSED'
        ELSE 'FAILED'
    END AS record_validation;


-- ============================================================
-- END OF CLEANING STAGING LAYER
-- ============================================================
