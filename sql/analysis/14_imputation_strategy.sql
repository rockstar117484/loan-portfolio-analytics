
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 17: IMPUTATION STRATEGY AND CANDIDATE GENERATION
-- ============================================================

CREATE SCHEMA IF NOT EXISTS cleaning;


-- ------------------------------------------------------------
-- 1. BUILD INCOME REFERENCE STATISTICS
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW cleaning.income_imputation_reference AS

WITH segment_stats AS (
    SELECT
        "loan_type",
        "occupancy_type",
        "Region",
        COUNT(*) FILTER (WHERE income > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY income)
            FILTER (WHERE income > 0)
            AS median_income
    FROM raw.raw_loans
    GROUP BY "loan_type", "occupancy_type", "Region"
),

pair_stats AS (
    SELECT
        "loan_type",
        "occupancy_type",
        COUNT(*) FILTER (WHERE income > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY income)
            FILTER (WHERE income > 0)
            AS median_income
    FROM raw.raw_loans
    GROUP BY "loan_type", "occupancy_type"
),

loan_stats AS (
    SELECT
        "loan_type",
        COUNT(*) FILTER (WHERE income > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY income)
            FILTER (WHERE income > 0)
            AS median_income
    FROM raw.raw_loans
    GROUP BY "loan_type"
),

global_stats AS (
    SELECT
        COUNT(*) FILTER (WHERE income > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY income)
            FILTER (WHERE income > 0)
            AS median_income
    FROM raw.raw_loans
)

SELECT
    s."loan_type",
    s."occupancy_type",
    s."Region",

    s.valid_count AS segment_valid_count,
    s.median_income AS segment_median,

    p.valid_count AS pair_valid_count,
    p.median_income AS pair_median,

    l.valid_count AS loan_valid_count,
    l.median_income AS loan_median,

    g.valid_count AS global_valid_count,
    g.median_income AS global_median

FROM segment_stats s

LEFT JOIN pair_stats p
    ON p."loan_type" IS NOT DISTINCT FROM s."loan_type"
   AND p."occupancy_type" IS NOT DISTINCT FROM s."occupancy_type"

LEFT JOIN loan_stats l
    ON l."loan_type" IS NOT DISTINCT FROM s."loan_type"

CROSS JOIN global_stats g;


-- ------------------------------------------------------------
-- 2. BUILD PROPERTY VALUE REFERENCE STATISTICS
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW cleaning.property_imputation_reference AS

WITH segment_stats AS (
    SELECT
        "loan_type",
        "occupancy_type",
        "Region",
        COUNT(*) FILTER (WHERE "property_value" > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY "property_value")
            FILTER (WHERE "property_value" > 0)
            AS median_property
    FROM raw.raw_loans
    GROUP BY "loan_type", "occupancy_type", "Region"
),

pair_stats AS (
    SELECT
        "loan_type",
        "occupancy_type",
        COUNT(*) FILTER (WHERE "property_value" > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY "property_value")
            FILTER (WHERE "property_value" > 0)
            AS median_property
    FROM raw.raw_loans
    GROUP BY "loan_type", "occupancy_type"
),

loan_stats AS (
    SELECT
        "loan_type",
        COUNT(*) FILTER (WHERE "property_value" > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY "property_value")
            FILTER (WHERE "property_value" > 0)
            AS median_property
    FROM raw.raw_loans
    GROUP BY "loan_type"
),

global_stats AS (
    SELECT
        COUNT(*) FILTER (WHERE "property_value" > 0)
            AS valid_count,
        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY "property_value")
            FILTER (WHERE "property_value" > 0)
            AS median_property
    FROM raw.raw_loans
)

SELECT
    s."loan_type",
    s."occupancy_type",
    s."Region",

    s.valid_count AS segment_valid_count,
    s.median_property AS segment_median,

    p.valid_count AS pair_valid_count,
    p.median_property AS pair_median,

    l.valid_count AS loan_valid_count,
    l.median_property AS loan_median,

    g.valid_count AS global_valid_count,
    g.median_property AS global_median

FROM segment_stats s

LEFT JOIN pair_stats p
    ON p."loan_type" IS NOT DISTINCT FROM s."loan_type"
   AND p."occupancy_type" IS NOT DISTINCT FROM s."occupancy_type"

LEFT JOIN loan_stats l
    ON l."loan_type" IS NOT DISTINCT FROM s."loan_type"

CROSS JOIN global_stats g;


-- ------------------------------------------------------------
-- 3. GENERATE IMPUTATION CANDIDATES
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW cleaning.loan_imputation_candidates AS

SELECT

    r."ID",

    r.income AS original_income,
    r."property_value" AS original_property_value,

    r."Status",

    -- INCOME CANDIDATE

    CASE
        WHEN r.income > 0
            THEN r.income

        WHEN ir.segment_valid_count >= 30
            THEN ir.segment_median

        WHEN ir.pair_valid_count >= 30
            THEN ir.pair_median

        WHEN ir.loan_valid_count >= 30
            THEN ir.loan_median

        WHEN ir.global_valid_count >= 30
            THEN ir.global_median

        ELSE NULL
    END AS proposed_income,

    CASE
        WHEN r.income > 0
            THEN 'NOT_REQUIRED'

        WHEN ir.segment_valid_count >= 30
            THEN 'SEGMENT_MEDIAN'

        WHEN ir.pair_valid_count >= 30
            THEN 'PAIR_MEDIAN'

        WHEN ir.loan_valid_count >= 30
            THEN 'LOAN_TYPE_MEDIAN'

        WHEN ir.global_valid_count >= 30
            THEN 'GLOBAL_MEDIAN'

        ELSE 'UNRESOLVED'
    END AS income_imputation_method,

    -- PROPERTY VALUE CANDIDATE

    CASE
        WHEN r."property_value" > 0
            THEN r."property_value"

        WHEN pr.segment_valid_count >= 30
            THEN pr.segment_median

        WHEN pr.pair_valid_count >= 30
            THEN pr.pair_median

        WHEN pr.loan_valid_count >= 30
            THEN pr.loan_median

        WHEN pr.global_valid_count >= 30
            THEN pr.global_median

        ELSE NULL
    END AS proposed_property_value,

    CASE
        WHEN r."property_value" > 0
            THEN 'NOT_REQUIRED'

        WHEN pr.segment_valid_count >= 30
            THEN 'SEGMENT_MEDIAN'

        WHEN pr.pair_valid_count >= 30
            THEN 'PAIR_MEDIAN'

        WHEN pr.loan_valid_count >= 30
            THEN 'LOAN_TYPE_MEDIAN'

        WHEN pr.global_valid_count >= 30
            THEN 'GLOBAL_MEDIAN'

        ELSE 'UNRESOLVED'
    END AS property_imputation_method

FROM raw.raw_loans r

LEFT JOIN cleaning.income_imputation_reference ir
    ON ir."loan_type" IS NOT DISTINCT FROM r."loan_type"
   AND ir."occupancy_type" IS NOT DISTINCT FROM r."occupancy_type"
   AND ir."Region" IS NOT DISTINCT FROM r."Region"

LEFT JOIN cleaning.property_imputation_reference pr
    ON pr."loan_type" IS NOT DISTINCT FROM r."loan_type"
   AND pr."occupancy_type" IS NOT DISTINCT FROM r."occupancy_type"
   AND pr."Region" IS NOT DISTINCT FROM r."Region";


-- ------------------------------------------------------------
-- 4. INCOME IMPUTATION METHOD DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    income_imputation_method,
    COUNT(*) AS record_count
FROM cleaning.loan_imputation_candidates
GROUP BY income_imputation_method
ORDER BY record_count DESC;


-- ------------------------------------------------------------
-- 5. PROPERTY IMPUTATION METHOD DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    property_imputation_method,
    COUNT(*) AS record_count
FROM cleaning.loan_imputation_candidates
GROUP BY property_imputation_method
ORDER BY record_count DESC;


-- ------------------------------------------------------------
-- 6. FINAL IMPUTATION CANDIDATE SUMMARY
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE original_income IS NULL
           OR original_income <= 0
    ) AS income_records_requiring_review,

    COUNT(*) FILTER (
        WHERE proposed_income IS NOT NULL
          AND (original_income IS NULL OR original_income <= 0)
    ) AS income_candidates_generated,

    COUNT(*) FILTER (
        WHERE income_imputation_method = 'UNRESOLVED'
    ) AS unresolved_income_records,

    COUNT(*) FILTER (
        WHERE original_property_value IS NULL
           OR original_property_value <= 0
    ) AS property_records_requiring_review,

    COUNT(*) FILTER (
        WHERE proposed_property_value IS NOT NULL
          AND (
              original_property_value IS NULL
              OR original_property_value <= 0
          )
    ) AS property_candidates_generated,

    COUNT(*) FILTER (
        WHERE property_imputation_method = 'UNRESOLVED'
    ) AS unresolved_property_records

FROM cleaning.loan_imputation_candidates;


-- ------------------------------------------------------------
-- 7. VALIDATE ORIGINAL DATA REMAINS UNCHANGED
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_ids,

    COUNT(*) FILTER (
        WHERE income IS NULL
    ) AS original_missing_income,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS original_missing_property

FROM raw.raw_loans;


-- ============================================================
-- END OF STEP 17
-- ============================================================
