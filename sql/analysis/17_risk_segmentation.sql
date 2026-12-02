
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 20: RISK SEGMENTATION & BORROWER PROFILING
-- Dataset: 148,670 Mortgage Records
-- ============================================================

CREATE SCHEMA IF NOT EXISTS analysis;

DROP TABLE IF EXISTS analysis.loan_risk_segments;


-- ------------------------------------------------------------
-- 1. BUILD BORROWER RISK SCREENING SCORE
-- ------------------------------------------------------------

CREATE TABLE analysis.loan_risk_segments AS

WITH risk_indicators AS (

    SELECT
        *,

        -- CREDIT SCORE RISK
        CASE
            WHEN credit_score_band IN ('POOR', 'FAIR')
                THEN 1
            ELSE 0
        END AS credit_risk_flag,

        -- AFFORDABILITY RISK
        CASE
            WHEN affordability_segment IN ('HIGH', 'VERY_HIGH')
                THEN 1
            ELSE 0
        END AS affordability_risk_flag,

        -- INTEREST RATE RISK SCREEN
        CASE
            WHEN interest_rate_quality = 'EXTREME'
                THEN 1
            ELSE 0
        END AS interest_rate_risk_flag

    FROM analysis.loan_feature_engineered
),

scored_borrowers AS (

    SELECT
        *,

        (
            high_ltv_flag::INTEGER
            + high_dti_flag::INTEGER
            + credit_risk_flag
            + affordability_risk_flag
            + interest_rate_risk_flag
        ) AS risk_screening_score

    FROM risk_indicators
),

classified_borrowers AS (

    SELECT
        *,

        CASE
            WHEN risk_screening_score = 0
                THEN 'LOW_RISK'

            WHEN risk_screening_score = 1
                THEN 'MODERATE_RISK'

            WHEN risk_screening_score = 2
                THEN 'ELEVATED_RISK'

            ELSE 'HIGH_RISK'

        END AS risk_category

    FROM scored_borrowers
)

SELECT *
FROM classified_borrowers;


-- ------------------------------------------------------------
-- 2. ADD PRIMARY KEY
-- ------------------------------------------------------------

ALTER TABLE analysis.loan_risk_segments
ADD PRIMARY KEY ("ID");


-- ------------------------------------------------------------
-- 3. OVERALL RISK DISTRIBUTION
-- ------------------------------------------------------------

SELECT

    risk_category,

    COUNT(*) AS borrower_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM analysis.loan_risk_segments

GROUP BY risk_category

ORDER BY
    CASE risk_category
        WHEN 'LOW_RISK' THEN 1
        WHEN 'MODERATE_RISK' THEN 2
        WHEN 'ELEVATED_RISK' THEN 3
        WHEN 'HIGH_RISK' THEN 4
    END;


-- ------------------------------------------------------------
-- 4. RISK SCORE DISTRIBUTION
-- ------------------------------------------------------------

SELECT

    risk_screening_score,

    COUNT(*) AS borrower_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM analysis.loan_risk_segments

GROUP BY risk_screening_score

ORDER BY risk_screening_score;


-- ------------------------------------------------------------
-- 5. STATUS DISTRIBUTION BY RISK CATEGORY
-- ------------------------------------------------------------

SELECT

    risk_category,

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE "Status" = 0
    ) AS status_0_count,

    COUNT(*) FILTER (
        WHERE "Status" = 1
    ) AS status_1_count,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "Status" = 1
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS status_1_percentage

FROM analysis.loan_risk_segments

GROUP BY risk_category

ORDER BY
    CASE risk_category
        WHEN 'LOW_RISK' THEN 1
        WHEN 'MODERATE_RISK' THEN 2
        WHEN 'ELEVATED_RISK' THEN 3
        WHEN 'HIGH_RISK' THEN 4
    END;


-- ------------------------------------------------------------
-- 6. RISK PROFILE BY CREDIT SCORE
-- ------------------------------------------------------------

SELECT

    credit_score_band,

    risk_category,

    COUNT(*) AS borrower_count,

    ROUND(
        AVG(loan_amount), 2
    ) AS average_loan_amount,

    ROUND(
        AVG(income_clean), 2
    ) AS average_income

FROM analysis.loan_risk_segments

GROUP BY
    credit_score_band,
    risk_category

ORDER BY
    credit_score_band,
    risk_category;


-- ------------------------------------------------------------
-- 7. RISK PROFILE BY REGION
-- ------------------------------------------------------------

SELECT

    "Region",

    risk_category,

    COUNT(*) AS loan_count,

    ROUND(
        AVG(calculated_ltv_pct), 2
    ) AS average_ltv,

    ROUND(
        AVG(dtir1), 2
    ) AS average_dti

FROM analysis.loan_risk_segments

GROUP BY
    "Region",
    risk_category

ORDER BY
    "Region",
    risk_category;


-- ------------------------------------------------------------
-- 8. HIGH RISK BORROWER EXPOSURE
-- ------------------------------------------------------------

SELECT

    risk_category,

    COUNT(*) AS borrower_count,

    ROUND(
        SUM(loan_amount), 2
    ) AS total_loan_exposure,

    ROUND(
        AVG(loan_amount), 2
    ) AS average_loan_size,

    ROUND(
        AVG(calculated_ltv_pct), 2
    ) AS average_ltv,

    ROUND(
        AVG(loan_to_income_multiple), 2
    ) AS average_loan_to_income

FROM analysis.loan_risk_segments

GROUP BY risk_category

ORDER BY
    total_loan_exposure DESC;


-- ------------------------------------------------------------
-- 9. RISK INDICATOR CONTRIBUTION
-- ------------------------------------------------------------

SELECT

    COUNT(*) FILTER (
        WHERE high_ltv_flag
    ) AS high_ltv_borrowers,

    COUNT(*) FILTER (
        WHERE high_dti_flag
    ) AS high_dti_borrowers,

    COUNT(*) FILTER (
        WHERE credit_risk_flag = 1
    ) AS credit_risk_borrowers,

    COUNT(*) FILTER (
        WHERE affordability_risk_flag = 1
    ) AS affordability_risk_borrowers,

    COUNT(*) FILTER (
        WHERE interest_rate_risk_flag = 1
    ) AS interest_rate_risk_borrowers

FROM analysis.loan_risk_segments;


-- ------------------------------------------------------------
-- 10. FINAL TABLE VALIDATION
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_ids,

    COUNT(*) FILTER (
        WHERE risk_category IS NULL
    ) AS missing_risk_categories,

    MIN(risk_screening_score) AS minimum_risk_score,

    MAX(risk_screening_score) AS maximum_risk_score,

    COUNT(*) FILTER (
        WHERE "Status" IS NULL
    ) AS missing_status

FROM analysis.loan_risk_segments;


-- ============================================================
-- END OF STEP 20
-- ============================================================
