
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 18: IMPUTATION VALIDATION & FINAL CLEANED DATASET
-- ============================================================

CREATE SCHEMA IF NOT EXISTS cleaning;


-- ------------------------------------------------------------
-- 1. VALIDATE IMPUTATION CANDIDATES
-- ------------------------------------------------------------

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE original_income IS NULL OR original_income <= 0
    ) AS income_needing_imputation,

    COUNT(*) FILTER (
        WHERE proposed_income IS NOT NULL
    ) AS records_with_income_candidate,

    COUNT(*) FILTER (
        WHERE proposed_income IS NULL
    ) AS records_without_income_candidate,

    COUNT(*) FILTER (
        WHERE proposed_income <= 0
    ) AS invalid_income_candidates,

    COUNT(*) FILTER (
        WHERE original_property_value IS NULL
           OR original_property_value <= 0
    ) AS property_needing_imputation,

    COUNT(*) FILTER (
        WHERE proposed_property_value IS NOT NULL
    ) AS records_with_property_candidate,

    COUNT(*) FILTER (
        WHERE proposed_property_value IS NULL
    ) AS records_without_property_candidate,

    COUNT(*) FILTER (
        WHERE proposed_property_value <= 0
    ) AS invalid_property_candidates

FROM cleaning.loan_imputation_candidates;


-- ------------------------------------------------------------
-- 2. ESTABLISH OUTLIER REFERENCE BOUNDARIES
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW cleaning.imputation_outlier_bounds AS

SELECT
    PERCENTILE_CONT(0.01)
        WITHIN GROUP (ORDER BY income)
        FILTER (WHERE income > 0) AS income_p01,

    PERCENTILE_CONT(0.99)
        WITHIN GROUP (ORDER BY income)
        FILTER (WHERE income > 0) AS income_p99,

    PERCENTILE_CONT(0.01)
        WITHIN GROUP (ORDER BY "property_value")
        FILTER (WHERE "property_value" > 0)
        AS property_p01,

    PERCENTILE_CONT(0.99)
        WITHIN GROUP (ORDER BY "property_value")
        FILTER (WHERE "property_value" > 0)
        AS property_p99

FROM raw.raw_loans;


-- ------------------------------------------------------------
-- 3. CHECK EXTREME IMPUTATION CANDIDATES
-- ------------------------------------------------------------

SELECT
    COUNT(*) FILTER (
        WHERE (original_income IS NULL OR original_income <= 0)
          AND proposed_income IS NOT NULL
          AND (
              proposed_income < b.income_p01
              OR proposed_income > b.income_p99
          )
    ) AS extreme_income_candidates,

    COUNT(*) FILTER (
        WHERE (
            original_property_value IS NULL
            OR original_property_value <= 0
        )
          AND proposed_property_value IS NOT NULL
          AND (
              proposed_property_value < b.property_p01
              OR proposed_property_value > b.property_p99
          )
    ) AS extreme_property_candidates

FROM cleaning.loan_imputation_candidates c
CROSS JOIN cleaning.imputation_outlier_bounds b;


-- ------------------------------------------------------------
-- 4. GENERATE FINAL CLEANED DATASET
-- ------------------------------------------------------------

DROP TABLE IF EXISTS cleaning.loan_cleaned;

CREATE TABLE cleaning.loan_cleaned AS

SELECT
    r.*,

    c.proposed_income AS income_clean,

    CASE
        WHEN r.income IS NULL OR r.income <= 0
        THEN TRUE
        ELSE FALSE
    END AS income_was_missing,

    CASE
        WHEN r.income IS NULL OR r.income <= 0
        THEN c.income_imputation_method
        ELSE 'ORIGINAL_VALUE'
    END AS income_cleaning_method,

    c.proposed_property_value AS property_value_clean,

    CASE
        WHEN r."property_value" IS NULL
          OR r."property_value" <= 0
        THEN TRUE
        ELSE FALSE
    END AS property_value_was_missing,

    CASE
        WHEN r."property_value" IS NULL
          OR r."property_value" <= 0
        THEN c.property_imputation_method
        ELSE 'ORIGINAL_VALUE'
    END AS property_cleaning_method,

    CASE
        WHEN (
            r.income IS NULL OR r.income <= 0
        )
        AND c.proposed_income IS NOT NULL
        AND (
            c.proposed_income < b.income_p01
            OR c.proposed_income > b.income_p99
        )
        THEN TRUE
        ELSE FALSE
    END AS income_imputation_extreme_flag,

    CASE
        WHEN (
            r."property_value" IS NULL
            OR r."property_value" <= 0
        )
        AND c.proposed_property_value IS NOT NULL
        AND (
            c.proposed_property_value < b.property_p01
            OR c.proposed_property_value > b.property_p99
        )
        THEN TRUE
        ELSE FALSE
    END AS property_imputation_extreme_flag

FROM raw.raw_loans r

INNER JOIN cleaning.loan_imputation_candidates c
    ON r."ID" = c."ID"

CROSS JOIN cleaning.imputation_outlier_bounds b;


-- ------------------------------------------------------------
-- 5. ADD PRIMARY KEY
-- ------------------------------------------------------------

ALTER TABLE cleaning.loan_cleaned
ADD PRIMARY KEY ("ID");


-- ------------------------------------------------------------
-- 6. FINAL DATASET INTEGRITY VALIDATION
-- ------------------------------------------------------------

DO $$

DECLARE
    raw_count BIGINT;
    clean_count BIGINT;
    raw_unique_ids BIGINT;
    clean_unique_ids BIGINT;
    invalid_income BIGINT;
    invalid_property BIGINT;

BEGIN

    SELECT COUNT(*), COUNT(DISTINCT "ID")
    INTO raw_count, raw_unique_ids
    FROM raw.raw_loans;

    SELECT
        COUNT(*),
        COUNT(DISTINCT "ID"),
        COUNT(*) FILTER (WHERE income_clean < 0),
        COUNT(*) FILTER (WHERE property_value_clean < 0)

    INTO
        clean_count,
        clean_unique_ids,
        invalid_income,
        invalid_property

    FROM cleaning.loan_cleaned;

    IF raw_count <> clean_count THEN
        RAISE EXCEPTION
            'Record count mismatch: Raw %, Cleaned %',
            raw_count, clean_count;
    END IF;

    IF raw_unique_ids <> clean_unique_ids THEN
        RAISE EXCEPTION
            'Unique ID mismatch between raw and cleaned data';
    END IF;

    IF invalid_income > 0 OR invalid_property > 0 THEN
        RAISE EXCEPTION
            'Negative values detected in cleaned financial columns';
    END IF;

    RAISE NOTICE 'DATASET INTEGRITY VALIDATION PASSED';

END $$;


-- ------------------------------------------------------------
-- 7. FINAL CLEANING SUMMARY
-- ------------------------------------------------------------

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_ids,

    COUNT(*) FILTER (
        WHERE income_was_missing
    ) AS income_values_imputed,

    COUNT(*) FILTER (
        WHERE property_value_was_missing
    ) AS property_values_imputed,

    COUNT(*) FILTER (
        WHERE income_clean IS NULL
    ) AS remaining_missing_income,

    COUNT(*) FILTER (
        WHERE property_value_clean IS NULL
    ) AS remaining_missing_property,

    COUNT(*) FILTER (
        WHERE income_imputation_extreme_flag
    ) AS extreme_income_flags,

    COUNT(*) FILTER (
        WHERE property_imputation_extreme_flag
    ) AS extreme_property_flags

FROM cleaning.loan_cleaned;


-- ------------------------------------------------------------
-- 8. IMPUTATION METHOD DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    income_cleaning_method,
    COUNT(*) AS record_count
FROM cleaning.loan_cleaned
GROUP BY income_cleaning_method
ORDER BY record_count DESC;


SELECT
    property_cleaning_method,
    COUNT(*) AS record_count
FROM cleaning.loan_cleaned
GROUP BY property_cleaning_method
ORDER BY record_count DESC;


-- ------------------------------------------------------------
-- 9. ORIGINAL VS CLEANED FINANCIAL DISTRIBUTIONS
-- ------------------------------------------------------------

SELECT
    'Original Income' AS metric,
    COUNT(income) AS valid_records,
    ROUND(AVG(income)::NUMERIC, 2) AS average_value,
    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY income)::NUMERIC,
        2
    ) AS median_value

FROM raw.raw_loans
WHERE income > 0

UNION ALL

SELECT
    'Cleaned Income',
    COUNT(income_clean),
    ROUND(AVG(income_clean)::NUMERIC, 2),
    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY income_clean)::NUMERIC,
        2
    )

FROM cleaning.loan_cleaned
WHERE income_clean > 0

UNION ALL

SELECT
    'Original Property',
    COUNT("property_value"),
    ROUND(AVG("property_value")::NUMERIC, 2),
    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY "property_value")::NUMERIC,
        2
    )

FROM raw.raw_loans
WHERE "property_value" > 0

UNION ALL

SELECT
    'Cleaned Property',
    COUNT(property_value_clean),
    ROUND(AVG(property_value_clean)::NUMERIC, 2),
    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY property_value_clean)::NUMERIC,
        2
    )

FROM cleaning.loan_cleaned
WHERE property_value_clean > 0;


-- ------------------------------------------------------------
-- 10. VERIFY RAW DATA REMAINS UNCHANGED
-- ------------------------------------------------------------

SELECT
    COUNT(*) AS original_raw_records,
    COUNT(DISTINCT "ID") AS original_unique_ids
FROM raw.raw_loans;


-- ============================================================
-- END OF STEP 18
-- ============================================================
