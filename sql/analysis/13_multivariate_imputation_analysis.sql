
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 16: MULTIVARIATE IMPUTATION ANALYSIS
-- ============================================================

CREATE SCHEMA IF NOT EXISTS cleaning;


-- 1. CREATE MULTIVARIATE SEGMENT REFERENCE

CREATE OR REPLACE VIEW
cleaning.multivariate_imputation_reference AS

SELECT

    COALESCE("loan_type"::TEXT, '<NULL>')
        AS loan_type_segment,

    COALESCE("occupancy_type"::TEXT, '<NULL>')
        AS occupancy_segment,

    COALESCE("Region"::TEXT, '<NULL>')
        AS region_segment,

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income_records,

    COUNT(*) FILTER (
        WHERE "income" > 0
    ) AS valid_income_records,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "income"
        ) FILTER (
            WHERE "income" > 0
        )::NUMERIC,
        2
    ) AS median_income,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_records,

    COUNT(*) FILTER (
        WHERE "property_value" > 0
    ) AS valid_property_records,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "property_value"
        ) FILTER (
            WHERE "property_value" > 0
        )::NUMERIC,
        2
    ) AS median_property_value,

    COUNT(*) FILTER (
        WHERE "Status" = 0
    ) AS status_0_records,

    COUNT(*) FILTER (
        WHERE "Status" = 1
    ) AS status_1_records

FROM raw.raw_loans

GROUP BY
    "loan_type",
    "occupancy_type",
    "Region";


-- 2. INSPECT ALL MULTIVARIATE SEGMENTS

SELECT *

FROM cleaning.multivariate_imputation_reference

ORDER BY total_records DESC;


-- 3. IDENTIFY RELIABLE INCOME IMPUTATION SEGMENTS

SELECT

    loan_type_segment,
    occupancy_segment,
    region_segment,

    total_records,
    missing_income_records,
    valid_income_records,

    median_income,

    ROUND(
        100.0 * missing_income_records /
        NULLIF(total_records, 0),
        2
    ) AS income_missing_percentage,

    CASE
        WHEN total_records >= 100
             AND valid_income_records >= 30
        THEN 'CANDIDATE_FOR_REVIEW'

        ELSE 'INSUFFICIENT_SUPPORT'
    END AS candidate_status

FROM cleaning.multivariate_imputation_reference

WHERE missing_income_records > 0

ORDER BY
    missing_income_records DESC;


-- 4. IDENTIFY RELIABLE PROPERTY IMPUTATION SEGMENTS

SELECT

    loan_type_segment,
    occupancy_segment,
    region_segment,

    total_records,
    missing_property_records,
    valid_property_records,

    median_property_value,

    ROUND(
        100.0 * missing_property_records /
        NULLIF(total_records, 0),
        2
    ) AS property_missing_percentage,

    CASE
        WHEN total_records >= 100
             AND valid_property_records >= 30
        THEN 'CANDIDATE_FOR_REVIEW'

        ELSE 'INSUFFICIENT_SUPPORT'
    END AS candidate_status

FROM cleaning.multivariate_imputation_reference

WHERE missing_property_records > 0

ORDER BY
    missing_property_records DESC;


-- 5. FIND SEGMENTS WHERE BOTH FIELDS ARE MISSING

SELECT

    loan_type_segment,
    occupancy_segment,
    region_segment,

    total_records,

    missing_income_records,
    missing_property_records,

    valid_income_records,
    valid_property_records,

    median_income,
    median_property_value

FROM cleaning.multivariate_imputation_reference

WHERE missing_income_records > 0
  AND missing_property_records > 0

ORDER BY total_records DESC;


-- 6. CHECK STATUS COMPOSITION OF PROPERTY MISSINGNESS

SELECT

    COALESCE("loan_type"::TEXT, '<NULL>')
        AS loan_type,

    COALESCE("occupancy_type"::TEXT, '<NULL>')
        AS occupancy_type,

    COALESCE("Region"::TEXT, '<NULL>')
        AS region,

    COUNT(*) FILTER (
        WHERE "Status" = 0
    ) AS status_0_total,

    COUNT(*) FILTER (
        WHERE "Status" = 1
    ) AS status_1_total,

    COUNT(*) FILTER (
        WHERE "Status" = 0
          AND "property_value" IS NULL
    ) AS status_0_missing_property,

    COUNT(*) FILTER (
        WHERE "Status" = 1
          AND "property_value" IS NULL
    ) AS status_1_missing_property

FROM raw.raw_loans

GROUP BY
    "loan_type",
    "occupancy_type",
    "Region"

HAVING COUNT(*) >= 100

ORDER BY status_1_missing_property DESC;


-- 7. FINAL SEGMENT QUALITY SUMMARY

SELECT

    COUNT(*) AS total_segments,

    COUNT(*) FILTER (
        WHERE total_records >= 100
    ) AS segments_with_100_records,

    COUNT(*) FILTER (
        WHERE valid_income_records >= 30
    ) AS segments_with_reliable_income_sample,

    COUNT(*) FILTER (
        WHERE valid_property_records >= 30
    ) AS segments_with_reliable_property_sample,

    COUNT(*) FILTER (
        WHERE missing_income_records > 0
    ) AS segments_with_missing_income,

    COUNT(*) FILTER (
        WHERE missing_property_records > 0
    ) AS segments_with_missing_property

FROM cleaning.multivariate_imputation_reference;


-- ============================================================
-- END OF MULTIVARIATE IMPUTATION ANALYSIS
-- ============================================================
