
-- STEP 26: STATISTICAL ANALYSIS OF INTEREST RATE MISSINGNESS

-- 1. Create missingness indicator and examine association with status
SELECT
    "Status",
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_rates,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NOT NULL
    ) AS available_rates,
    COUNT(*) AS total_records
FROM analysis.loan_risk_segments
GROUP BY "Status"
ORDER BY "Status";


-- 2. Chi-square test: Status vs interest rate availability
WITH frequency AS (
    SELECT
        "Status",
        CASE
            WHEN rate_of_interest IS NULL THEN 'MISSING'
            ELSE 'AVAILABLE'
        END AS rate_status,
        COUNT(*) AS observed
    FROM analysis.loan_risk_segments
    GROUP BY "Status", rate_status
)
SELECT *
FROM frequency
ORDER BY "Status", rate_status;


-- 3. Compare available interest rates by loan type
SELECT
    loan_type,
    COUNT(rate_of_interest) AS observations,
    ROUND(AVG(rate_of_interest)::numeric, 3) AS mean_rate,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY rate_of_interest)::numeric, 3
    ) AS median_rate,
    ROUND(STDDEV(rate_of_interest)::numeric, 3) AS std_deviation
FROM analysis.loan_risk_segments
WHERE rate_of_interest IS NOT NULL
GROUP BY loan_type
ORDER BY loan_type;


-- 4. Compare interest rates by loan purpose
SELECT
    loan_purpose,
    COUNT(rate_of_interest) AS observations,
    ROUND(AVG(rate_of_interest)::numeric, 3) AS mean_rate,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY rate_of_interest)::numeric, 3
    ) AS median_rate
FROM analysis.loan_risk_segments
WHERE rate_of_interest IS NOT NULL
GROUP BY loan_purpose
ORDER BY loan_purpose;


-- 5. Final missingness summary
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE rate_of_interest IS NULL
    ) AS missing_records,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE rate_of_interest IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage
FROM analysis.loan_risk_segments;


-- END OF STEP 26
