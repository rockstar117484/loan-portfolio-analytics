
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 21: LOAN OUTCOME & PORTFOLIO PERFORMANCE ANALYSIS
-- Corrected PostgreSQL Version
-- ============================================================


-- ------------------------------------------------------------
-- 1. OVERALL PORTFOLIO STATUS DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    "Status",
    COUNT(*) AS total_loans,

    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS portfolio_percentage,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount,

    ROUND(SUM(loan_amount), 2)
        AS total_loan_exposure

FROM analysis.loan_risk_segments
GROUP BY "Status"
ORDER BY "Status";


-- ------------------------------------------------------------
-- 2. STATUS DISTRIBUTION BY RISK CATEGORY
-- ------------------------------------------------------------

SELECT
    risk_category,
    "Status",
    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        NULLIF(
            SUM(COUNT(*)) OVER (PARTITION BY risk_category),
            0
        ),
        2
    ) AS status_percentage

FROM analysis.loan_risk_segments

GROUP BY risk_category, "Status"

ORDER BY risk_category, "Status";


-- ------------------------------------------------------------
-- 3. LOAN PERFORMANCE BY CREDIT SCORE
-- ------------------------------------------------------------

SELECT
    credit_score_band,
    "Status",

    COUNT(*) AS loan_count,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount,

    ROUND(AVG(income_clean::numeric), 2)
        AS average_income,

    ROUND(AVG(calculated_ltv_pct::numeric), 2)
        AS average_ltv

FROM analysis.loan_risk_segments

GROUP BY credit_score_band, "Status"

ORDER BY credit_score_band, "Status";


-- ------------------------------------------------------------
-- 4. LOAN PERFORMANCE BY LOAN PURPOSE
-- ------------------------------------------------------------

SELECT
    loan_purpose,
    "Status",

    COUNT(*) AS loan_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (PARTITION BY loan_purpose),
        2
    ) AS status_percentage,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount

FROM analysis.loan_risk_segments

GROUP BY loan_purpose, "Status"

ORDER BY loan_purpose, "Status";


-- ------------------------------------------------------------
-- 5. REGIONAL PORTFOLIO PERFORMANCE
-- ------------------------------------------------------------

SELECT
    "Region",
    "Status",

    COUNT(*) AS loan_count,

    ROUND(SUM(loan_amount), 2)
        AS total_exposure,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount,

    ROUND(AVG(calculated_ltv_pct::numeric), 2)
        AS average_ltv,

    ROUND(AVG(dtir1::numeric), 2)
        AS average_dti

FROM analysis.loan_risk_segments

GROUP BY "Region", "Status"

ORDER BY "Region", "Status";


-- ------------------------------------------------------------
-- 6. PORTFOLIO PERFORMANCE BY PROPERTY TYPE
-- ------------------------------------------------------------

SELECT
    construction_type,
    "Status",

    COUNT(*) AS loan_count,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount,

    ROUND(AVG(property_value_clean::numeric), 2)
        AS average_property_value,

    ROUND(AVG(calculated_ltv_pct::numeric), 2)
        AS average_ltv

FROM analysis.loan_risk_segments

GROUP BY construction_type, "Status"

ORDER BY construction_type, "Status";


-- ------------------------------------------------------------
-- 7. INTEREST RATE ANALYSIS BY STATUS
-- ------------------------------------------------------------

SELECT
    "Status",

    COUNT(*) AS loan_count,

    ROUND(AVG(rate_of_interest::numeric), 3)
        AS average_interest_rate,

    ROUND(MIN(rate_of_interest)::numeric, 3)
        AS minimum_interest_rate,

    ROUND(MAX(rate_of_interest)::numeric, 3)
        AS maximum_interest_rate,

    ROUND(AVG("Interest_rate_spread"::numeric), 3)
        AS average_rate_spread

FROM analysis.loan_risk_segments

GROUP BY "Status"

ORDER BY "Status";


-- ------------------------------------------------------------
-- 8. LOAN EXPOSURE BY RISK CATEGORY
-- ------------------------------------------------------------

SELECT
    risk_category,

    COUNT(*) AS total_loans,

    ROUND(SUM(loan_amount), 2)
        AS total_exposure,

    ROUND(
        100.0 * SUM(loan_amount) /
        NULLIF(SUM(SUM(loan_amount)) OVER (), 0),
        2
    ) AS exposure_percentage,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_size

FROM analysis.loan_risk_segments

GROUP BY risk_category

ORDER BY total_exposure DESC;


-- ------------------------------------------------------------
-- 9. BORROWER AFFORDABILITY BY STATUS
-- ------------------------------------------------------------

SELECT
    "Status",

    COUNT(*) AS total_borrowers,

    ROUND(AVG(income_clean::numeric), 2)
        AS average_income,

    ROUND(AVG(loan_to_income_multiple::numeric), 2)
        AS average_loan_to_income,

    ROUND(AVG(dtir1::numeric), 2)
        AS average_dti,

    ROUND(AVG(calculated_ltv_pct::numeric), 2)
        AS average_ltv

FROM analysis.loan_risk_segments

GROUP BY "Status"

ORDER BY "Status";


-- ------------------------------------------------------------
-- 10. FINAL PORTFOLIO SUMMARY
-- ------------------------------------------------------------

SELECT

    COUNT(*) AS total_loans,

    COUNT(DISTINCT "ID") AS unique_borrowers,

    COUNT(*) FILTER (
        WHERE "Status" = 0
    ) AS status_0_loans,

    COUNT(*) FILTER (
        WHERE "Status" = 1
    ) AS status_1_loans,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "Status" = 1
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS status_1_percentage,

    ROUND(SUM(loan_amount), 2)
        AS total_portfolio_exposure,

    ROUND(AVG(loan_amount::numeric), 2)
        AS average_loan_amount,

    ROUND(AVG(income_clean::numeric), 2)
        AS average_borrower_income

FROM analysis.loan_risk_segments;


-- ============================================================
-- END OF STEP 21
-- ============================================================
