
-- ============================================================
-- STEP 23: INTEREST RATE MISSINGNESS INVESTIGATION
-- ============================================================

-- 1. Overall interest rate availability
SELECT
    COUNT(*) AS total_records,
    COUNT(rate_of_interest) AS available_rates,
    COUNT(*) - COUNT(rate_of_interest) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*),
        2
    ) AS missing_percentage
FROM analysis.loan_risk_segments;


-- 2. Missingness by loan status
SELECT
    "Status",
    COUNT(*) AS total_records,
    COUNT(rate_of_interest) AS available_rates,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*),
        2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY "Status"
ORDER BY "Status";


-- 3. Missingness by loan type
SELECT
    "loan_type",
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*),
        2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY "loan_type"
ORDER BY missing_percentage DESC;


-- 4. Missingness by loan purpose
SELECT
    "loan_purpose",
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*),
        2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY "loan_purpose"
ORDER BY missing_percentage DESC;


-- 5. Missingness by year
SELECT
    "year",
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*),
        2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY "year"
ORDER BY "year";


-- 6. Available interest rates by status
SELECT
    "Status",
    ROUND(AVG(rate_of_interest)::numeric, 3) AS average_rate,
    ROUND(MIN(rate_of_interest)::numeric, 3) AS minimum_rate,
    ROUND(MAX(rate_of_interest)::numeric, 3) AS maximum_rate
FROM analysis.loan_risk_segments
WHERE rate_of_interest IS NOT NULL
GROUP BY "Status"
ORDER BY "Status";

-- ============================================================
-- END OF STEP 23
-- ============================================================
