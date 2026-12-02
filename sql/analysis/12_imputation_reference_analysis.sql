
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 15: STATISTICAL IMPUTATION REFERENCE ANALYSIS
-- ============================================================

CREATE SCHEMA IF NOT EXISTS cleaning;


-- 1. GLOBAL IMPUTATION BENCHMARKS

SELECT
    COUNT(*) AS total_records,

    COUNT("income") AS available_income_records,

    COUNT(*) FILTER (
        WHERE "income" > 0
    ) AS positive_income_records,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "income"
        ) FILTER (
            WHERE "income" > 0
        )::NUMERIC, 2
    ) AS global_median_income,

    COUNT("property_value")
        AS available_property_records,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "property_value"
        ) FILTER (
            WHERE "property_value" > 0
        )::NUMERIC, 2
    ) AS global_median_property_value

FROM raw.raw_loans;


-- 2. CREATE SEGMENT-LEVEL IMPUTATION REFERENCE VIEW

CREATE OR REPLACE VIEW
    cleaning.imputation_reference_stats AS

SELECT
    dimensions.dimension,
    dimensions.category,

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE r."income" IS NULL
    ) AS missing_income_records,

    COUNT(*) FILTER (
        WHERE r."income" > 0
    ) AS valid_income_records,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE r."income" IS NULL
        ) / COUNT(*), 2
    ) AS income_missing_percentage,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY r."income"
        ) FILTER (
            WHERE r."income" > 0
        )::NUMERIC, 2
    ) AS median_income,

    COUNT(*) FILTER (
        WHERE r."property_value" IS NULL
    ) AS missing_property_records,

    COUNT(*) FILTER (
        WHERE r."property_value" > 0
    ) AS valid_property_records,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE r."property_value" IS NULL
        ) / COUNT(*), 2
    ) AS property_missing_percentage,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY r."property_value"
        ) FILTER (
            WHERE r."property_value" > 0
        )::NUMERIC, 2
    ) AS median_property_value

FROM raw.raw_loans r

CROSS JOIN LATERAL (
    VALUES
        ('Status', r."Status"::TEXT),

        ('loan_type',
            COALESCE(r."loan_type"::TEXT, '<NULL>')),

        ('loan_purpose',
            COALESCE(r."loan_purpose"::TEXT, '<NULL>')),

        ('occupancy_type',
            COALESCE(r."occupancy_type"::TEXT, '<NULL>')),

        ('construction_type',
            COALESCE(r."construction_type"::TEXT, '<NULL>')),

        ('Region',
            COALESCE(r."Region"::TEXT, '<NULL>')),

        ('credit_type',
            COALESCE(r."credit_type"::TEXT, '<NULL>'))

) AS dimensions(dimension, category)

GROUP BY
    dimensions.dimension,
    dimensions.category;


-- 3. REVIEW INCOME IMPUTATION CANDIDATES

SELECT
    dimension,
    category,
    total_records,
    missing_income_records,
    valid_income_records,
    income_missing_percentage,
    median_income

FROM cleaning.imputation_reference_stats

WHERE total_records >= 100

ORDER BY
    dimension,
    income_missing_percentage DESC;


-- 4. REVIEW PROPERTY VALUE IMPUTATION CANDIDATES

SELECT
    dimension,
    category,
    total_records,
    missing_property_records,
    valid_property_records,
    property_missing_percentage,
    median_property_value

FROM cleaning.imputation_reference_stats

WHERE total_records >= 100

ORDER BY
    dimension,
    property_missing_percentage DESC;


-- 5. IDENTIFY SEGMENTS WITH INSUFFICIENT OBSERVATIONS

SELECT
    dimension,
    category,
    total_records,
    valid_income_records,
    valid_property_records

FROM cleaning.imputation_reference_stats

WHERE total_records < 100

ORDER BY total_records;


-- 6. COMPARE GLOBAL AND SEGMENT MEDIANS

WITH global_stats AS (

    SELECT
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "income"
        ) FILTER (
            WHERE "income" > 0
        ) AS global_income_median,

        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "property_value"
        ) FILTER (
            WHERE "property_value" > 0
        ) AS global_property_median

    FROM raw.raw_loans

)

SELECT
    s.dimension,
    s.category,

    ROUND(g.global_income_median::NUMERIC, 2)
        AS global_income_median,

    s.median_income AS segment_income_median,

    ROUND(
        (
            100.0 *
            (s.median_income - g.global_income_median)
            / NULLIF(g.global_income_median, 0)
        )::NUMERIC, 2
    ) AS income_median_difference_percentage,

    ROUND(g.global_property_median::NUMERIC, 2)
        AS global_property_median,

    s.median_property_value
        AS segment_property_median,

    ROUND(
        (
            100.0 *
            (s.median_property_value - g.global_property_median)
            / NULLIF(g.global_property_median, 0)
        )::NUMERIC, 2
    ) AS property_median_difference_percentage

FROM cleaning.imputation_reference_stats s

CROSS JOIN global_stats g

WHERE s.total_records >= 100

ORDER BY s.dimension, s.category;


-- 7. FINAL REFERENCE ANALYSIS SUMMARY

SELECT
    dimension,

    COUNT(*) AS number_of_segments,

    SUM(total_records) AS segment_record_sum,

    ROUND(
        AVG(income_missing_percentage), 2
    ) AS average_income_missing_percentage,

    ROUND(
        AVG(property_missing_percentage), 2
    ) AS average_property_missing_percentage,

    COUNT(*) FILTER (
        WHERE median_income IS NOT NULL
    ) AS segments_with_income_reference,

    COUNT(*) FILTER (
        WHERE median_property_value IS NOT NULL
    ) AS segments_with_property_reference

FROM cleaning.imputation_reference_stats

GROUP BY dimension

ORDER BY dimension;


-- ============================================================
-- END OF IMPUTATION REFERENCE ANALYSIS
-- ============================================================
