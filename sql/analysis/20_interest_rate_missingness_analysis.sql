
-- STEP 25: INTEREST RATE MISSINGNESS ANALYSIS

-- 1. Overall interest rate availability
SELECT
    COUNT(*) AS total_records,
    COUNT(rate_of_interest) AS available_rates,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage
FROM analysis.loan_risk_segments;


-- 2. Missingness by loan type
SELECT
    loan_type,
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY loan_type
ORDER BY missing_percentage DESC;


-- 3. Missingness by loan purpose
SELECT
    loan_purpose,
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY loan_purpose
ORDER BY missing_percentage DESC;


-- 4. Interest rate distribution by loan type
SELECT
    loan_type,
    COUNT(rate_of_interest) AS available_records,
    ROUND(AVG(rate_of_interest)::numeric, 3) AS average_rate,
    ROUND(MIN(rate_of_interest)::numeric, 3) AS minimum_rate,
    ROUND(MAX(rate_of_interest)::numeric, 3) AS maximum_rate
FROM analysis.loan_risk_segments
WHERE rate_of_interest IS NOT NULL
GROUP BY loan_type
ORDER BY loan_type;


-- 5. Missingness by loan status and type
SELECT
    "Status",
    loan_type,
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage
FROM analysis.loan_risk_segments
GROUP BY "Status", loan_type
ORDER BY "Status", loan_type;


-- END OF STEP 25
