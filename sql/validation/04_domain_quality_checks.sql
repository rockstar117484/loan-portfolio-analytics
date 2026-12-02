
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 7: DOMAIN-LEVEL DATA QUALITY CHECKS
-- ============================================================


-- 1. NUMERICAL RANGE CHECKS

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "loan_amount" <= 0
    ) AS invalid_loan_amount,

    COUNT(*) FILTER (
        WHERE "income" < 0
    ) AS negative_income,

    COUNT(*) FILTER (
        WHERE "property_value" <= 0
    ) AS invalid_property_value,

    COUNT(*) FILTER (
        WHERE "Credit_Score" NOT BETWEEN 300 AND 850
    ) AS unusual_credit_scores,

    COUNT(*) FILTER (
        WHERE "rate_of_interest" < 0
    ) AS negative_interest_rates,

    COUNT(*) FILTER (
        WHERE "LTV" < 0
    ) AS negative_ltv,

    COUNT(*) FILTER (
        WHERE "dtir1" < 0
    ) AS negative_dti

FROM raw.raw_loans;


-- 2. LOAN AMOUNT DISTRIBUTION

SELECT
    MIN("loan_amount") AS minimum_loan,
    ROUND(AVG("loan_amount"), 2) AS average_loan,
    PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY "loan_amount") AS p25,
    PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY "loan_amount") AS median_loan,
    PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY "loan_amount") AS p75,
    MAX("loan_amount") AS maximum_loan
FROM raw.raw_loans;


-- 3. CREDIT SCORE DISTRIBUTION

SELECT
    MIN("Credit_Score") AS minimum_score,
    ROUND(AVG("Credit_Score"), 2) AS average_score,
    MAX("Credit_Score") AS maximum_score
FROM raw.raw_loans;


-- 4. AGE CATEGORY DISTRIBUTION

SELECT
    "age",
    COUNT(*) AS customer_count
FROM raw.raw_loans
GROUP BY "age"
ORDER BY customer_count DESC;


-- 5. LOAN PURPOSE DISTRIBUTION

SELECT
    "loan_purpose",
    COUNT(*) AS loan_count
FROM raw.raw_loans
GROUP BY "loan_purpose"
ORDER BY loan_count DESC;


-- 6. LOAN TYPE DISTRIBUTION

SELECT
    "loan_type",
    COUNT(*) AS loan_count
FROM raw.raw_loans
GROUP BY "loan_type"
ORDER BY loan_count DESC;


-- 7. CREDIT TYPE DISTRIBUTION

SELECT
    "credit_type",
    COUNT(*) AS loan_count
FROM raw.raw_loans
GROUP BY "credit_type"
ORDER BY loan_count DESC;


-- 8. INTEREST RATE SUMMARY

SELECT
    MIN("rate_of_interest") AS minimum_rate,
    ROUND(AVG("rate_of_interest"), 2) AS average_rate,
    MAX("rate_of_interest") AS maximum_rate
FROM raw.raw_loans;


-- 9. LTV AND DTI SUMMARY

SELECT
    ROUND(MIN("LTV"), 2) AS minimum_ltv,
    ROUND(AVG("LTV"), 2) AS average_ltv,
    ROUND(MAX("LTV"), 2) AS maximum_ltv,

    ROUND(MIN("dtir1"), 2) AS minimum_dti,
    ROUND(AVG("dtir1"), 2) AS average_dti,
    ROUND(MAX("dtir1"), 2) AS maximum_dti

FROM raw.raw_loans;


-- 10. STATUS DISTRIBUTION

SELECT
    "Status",
    COUNT(*) AS loan_count,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS percentage
FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";
