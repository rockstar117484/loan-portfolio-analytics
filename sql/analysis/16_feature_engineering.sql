
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 19: ADVANCED FEATURE ENGINEERING
-- Dataset: 148,670 Mortgage Records
-- ============================================================

CREATE SCHEMA IF NOT EXISTS analysis;

DROP TABLE IF EXISTS analysis.loan_feature_engineered;


-- ------------------------------------------------------------
-- 1. CALCULATE CORE FINANCIAL FEATURES
-- ------------------------------------------------------------

CREATE TABLE analysis.loan_feature_engineered AS

WITH base_features AS (

    SELECT
        c.*,

        -- CALCULATED LOAN TO VALUE
        CASE
            WHEN c.property_value_clean > 0
                 AND c.loan_amount > 0
            THEN ROUND(
                (
                    c.loan_amount::NUMERIC
                    / c.property_value_clean::NUMERIC
                    * 100
                ), 2
            )
            ELSE NULL
        END AS calculated_ltv_pct,

        -- LOAN TO INCOME MULTIPLE
        CASE
            WHEN c.income_clean > 0
                 AND c.loan_amount > 0
            THEN ROUND(
                (
                    c.loan_amount::NUMERIC
                    / c.income_clean::NUMERIC
                ), 4
            )
            ELSE NULL
        END AS loan_to_income_multiple,

        -- UPFRONT CHARGES AS PERCENTAGE OF LOAN
        CASE
            WHEN c.loan_amount > 0
                 AND c."Upfront_charges" IS NOT NULL
            THEN ROUND(
                (
                    c."Upfront_charges"
                    / c.loan_amount * 100
                ), 2
            )
            ELSE NULL
        END AS upfront_charge_pct,

        -- CREDIT SCORE SEGMENT
        CASE
            WHEN c."Credit_Score" BETWEEN 300 AND 579
                THEN 'POOR'

            WHEN c."Credit_Score" BETWEEN 580 AND 669
                THEN 'FAIR'

            WHEN c."Credit_Score" BETWEEN 670 AND 739
                THEN 'GOOD'

            WHEN c."Credit_Score" BETWEEN 740 AND 799
                THEN 'VERY_GOOD'

            WHEN c."Credit_Score" BETWEEN 800 AND 850
                THEN 'EXCELLENT'

            ELSE 'UNCLASSIFIED'
        END AS credit_score_band,

        -- DTI SCREENING
        CASE
            WHEN c.dtir1 IS NULL
                THEN 'MISSING'

            WHEN c.dtir1 <= 36
                THEN 'LOWER_DTI'

            WHEN c.dtir1 <= 43
                THEN 'MODERATE_DTI'

            ELSE 'HIGH_DTI'
        END AS dti_screening_band,

        -- INTEREST RATE VALIDATION
        CASE
            WHEN c.rate_of_interest IS NULL
                THEN 'MISSING'

            WHEN c.rate_of_interest <= 0
                THEN 'INVALID'

            WHEN c.rate_of_interest > 20
                THEN 'EXTREME'

            ELSE 'VALID'
        END AS interest_rate_quality

    FROM cleaning.loan_cleaned c
),


-- ------------------------------------------------------------
-- 2. GENERATE DATA-DRIVEN QUINTILES
-- ------------------------------------------------------------

ranked_features AS (

    SELECT
        b.*,

        NTILE(5) OVER (
            ORDER BY loan_amount
        ) AS loan_amount_quintile,

        NTILE(5) OVER (
            ORDER BY calculated_ltv_pct NULLS LAST
        ) AS ltv_quintile,

        NTILE(5) OVER (
            ORDER BY loan_to_income_multiple NULLS LAST
        ) AS loan_to_income_quintile,

        NTILE(4) OVER (
            ORDER BY rate_of_interest NULLS LAST
        ) AS interest_rate_quartile

    FROM base_features b
)


-- ------------------------------------------------------------
-- 3. FINAL ENGINEERED FEATURES
-- ------------------------------------------------------------

SELECT

    r.*,

    -- LOAN EXPOSURE SEGMENTS

    CASE
        WHEN loan_amount_quintile = 1 THEN 'VERY_LOW'
        WHEN loan_amount_quintile = 2 THEN 'LOW'
        WHEN loan_amount_quintile = 3 THEN 'MEDIUM'
        WHEN loan_amount_quintile = 4 THEN 'HIGH'
        WHEN loan_amount_quintile = 5 THEN 'VERY_HIGH'
    END AS loan_exposure_band,


    -- LTV SEGMENTS

    CASE
        WHEN calculated_ltv_pct IS NULL THEN 'UNAVAILABLE'
        WHEN ltv_quintile = 1 THEN 'VERY_LOW_LTV'
        WHEN ltv_quintile = 2 THEN 'LOW_LTV'
        WHEN ltv_quintile = 3 THEN 'MEDIUM_LTV'
        WHEN ltv_quintile = 4 THEN 'HIGH_LTV'
        WHEN ltv_quintile = 5 THEN 'VERY_HIGH_LTV'
    END AS ltv_segment,


    -- LOAN TO INCOME SEGMENTS

    CASE
        WHEN loan_to_income_multiple IS NULL
            THEN 'UNAVAILABLE'

        WHEN loan_to_income_quintile = 1
            THEN 'VERY_LOW'

        WHEN loan_to_income_quintile = 2
            THEN 'LOW'

        WHEN loan_to_income_quintile = 3
            THEN 'MEDIUM'

        WHEN loan_to_income_quintile = 4
            THEN 'HIGH'

        WHEN loan_to_income_quintile = 5
            THEN 'VERY_HIGH'
    END AS affordability_segment,


    -- INTEREST RATE SEGMENTS

    CASE
        WHEN rate_of_interest IS NULL THEN 'UNAVAILABLE'
        WHEN interest_rate_quartile = 1 THEN 'LOW_RATE'
        WHEN interest_rate_quartile = 2 THEN 'MODERATE_RATE'
        WHEN interest_rate_quartile = 3 THEN 'HIGH_RATE'
        WHEN interest_rate_quartile = 4 THEN 'VERY_HIGH_RATE'
    END AS interest_rate_segment,


    -- HIGH LTV SCREENING FLAG
    CASE
        WHEN calculated_ltv_pct > 80 THEN TRUE
        ELSE FALSE
    END AS high_ltv_flag,


    -- HIGH DTI SCREENING FLAG
    CASE
        WHEN dtir1 > 43 THEN TRUE
        ELSE FALSE
    END AS high_dti_flag,


    -- CREDIT SCORE VALIDATION
    CASE
        WHEN "Credit_Score" IS NULL THEN TRUE
        WHEN "Credit_Score" < 300
          OR "Credit_Score" > 850 THEN TRUE
        ELSE FALSE
    END AS invalid_credit_score_flag,


    -- ORIGINAL VS CALCULATED LTV COMPARISON
    CASE
        WHEN "LTV" IS NULL
          OR calculated_ltv_pct IS NULL
        THEN NULL

        WHEN ABS(
            "LTV" - calculated_ltv_pct
        ) > 1.0
        THEN TRUE

        ELSE FALSE
    END AS ltv_discrepancy_flag


FROM ranked_features r;


-- ------------------------------------------------------------
-- 4. ADD PRIMARY KEY
-- ------------------------------------------------------------

ALTER TABLE analysis.loan_feature_engineered
ADD PRIMARY KEY ("ID");


-- ------------------------------------------------------------
-- 5. FEATURE ENGINEERING SUMMARY
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_ids,

    COUNT(calculated_ltv_pct) AS calculated_ltv_records,

    COUNT(loan_to_income_multiple)
        AS loan_to_income_records,

    COUNT(upfront_charge_pct)
        AS upfront_charge_records,

    COUNT(*) FILTER (
        WHERE high_ltv_flag
    ) AS high_ltv_records,

    COUNT(*) FILTER (
        WHERE high_dti_flag
    ) AS high_dti_records,

    COUNT(*) FILTER (
        WHERE invalid_credit_score_flag
    ) AS invalid_credit_score_records,

    COUNT(*) FILTER (
        WHERE ltv_discrepancy_flag
    ) AS ltv_discrepancy_records

FROM analysis.loan_feature_engineered;


-- ------------------------------------------------------------
-- 6. CREDIT SCORE DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    credit_score_band,
    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM analysis.loan_feature_engineered

GROUP BY credit_score_band
ORDER BY loan_count DESC;


-- ------------------------------------------------------------
-- 7. LTV SEGMENT DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    ltv_segment,
    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM analysis.loan_feature_engineered

GROUP BY ltv_segment
ORDER BY ltv_segment;


-- ------------------------------------------------------------
-- 8. AFFORDABILITY SEGMENT DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    affordability_segment,
    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM analysis.loan_feature_engineered

GROUP BY affordability_segment
ORDER BY affordability_segment;


-- ------------------------------------------------------------
-- 9. DTI AND LTV RISK SCREENING
-- ------------------------------------------------------------

SELECT

    dti_screening_band,

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE high_ltv_flag
    ) AS high_ltv_loans,

    COUNT(*) FILTER (
        WHERE high_dti_flag
    ) AS high_dti_loans,

    COUNT(*) FILTER (
        WHERE high_ltv_flag AND high_dti_flag
    ) AS combined_high_risk_screening

FROM analysis.loan_feature_engineered

GROUP BY dti_screening_band
ORDER BY total_loans DESC;


-- ------------------------------------------------------------
-- 10. FINAL FEATURE ENGINEERING VALIDATION
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_records,

    COUNT(DISTINCT "ID") AS unique_ids,

    COUNT(*) FILTER (
        WHERE calculated_ltv_pct IS NULL
    ) AS missing_calculated_ltv,

    COUNT(*) FILTER (
        WHERE loan_to_income_multiple IS NULL
    ) AS missing_loan_to_income,

    COUNT(*) FILTER (
        WHERE income_clean IS NULL
    ) AS unresolved_income,

    COUNT(*) FILTER (
        WHERE property_value_clean IS NULL
    ) AS unresolved_property,

    COUNT(*) FILTER (
        WHERE "Status" IS NULL
    ) AS missing_status

FROM analysis.loan_feature_engineered;


-- ============================================================
-- END OF STEP 19
-- ============================================================
