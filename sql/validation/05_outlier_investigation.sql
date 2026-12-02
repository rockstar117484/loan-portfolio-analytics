
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 8: OUTLIER AND ANOMALY INVESTIGATION
-- ============================================================


-- 1. SUMMARY OF SUSPICIOUS VALUES

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "rate_of_interest" = 0
    ) AS zero_interest_rate,

    COUNT(*) FILTER (
        WHERE "LTV" > 100
    ) AS ltv_above_100,

    COUNT(*) FILTER (
        WHERE "LTV" > 150
    ) AS extreme_ltv,

    COUNT(*) FILTER (
        WHERE "dtir1" > 50
    ) AS high_dti,

    COUNT(*) FILTER (
        WHERE "Credit_Score" NOT BETWEEN 300 AND 850
    ) AS unusual_credit_score,

    COUNT(*) FILTER (
        WHERE "loan_amount" > 1000000
    ) AS loans_above_1m

FROM raw.raw_loans;


-- 2. INVESTIGATE ZERO INTEREST RATE RECORDS

SELECT
    "Status",
    COUNT(*) AS record_count,
    ROUND(AVG("loan_amount"), 2) AS average_loan,
    ROUND(AVG("Credit_Score"), 2) AS average_credit_score
FROM raw.raw_loans
WHERE "rate_of_interest" = 0
GROUP BY "Status"
ORDER BY "Status";


-- 3. INVESTIGATE EXTREME LTV VALUES

SELECT
    "ID",
    "loan_amount",
    "property_value",
    "LTV",
    "Status",
    "Credit_Score"
FROM raw.raw_loans
WHERE "LTV" > 100
ORDER BY "LTV" DESC
LIMIT 20;


-- 4. COMPARE REPORTED LTV WITH CALCULATED LTV

SELECT
    "ID",
    "loan_amount",
    "property_value",
    "LTV" AS reported_ltv,

    ROUND(
        100.0 * "loan_amount" /
        NULLIF("property_value", 0),
        2
    ) AS calculated_ltv,

    ROUND(
        "LTV" -
        (
            100.0 * "loan_amount" /
            NULLIF("property_value", 0)
        ),
        2
    ) AS ltv_difference

FROM raw.raw_loans
WHERE
    "loan_amount" > 0
    AND "property_value" > 0
    AND "LTV" > 100
ORDER BY "LTV" DESC
LIMIT 20;


-- 5. INVESTIGATE HIGH DTIR RECORDS

SELECT
    "ID",
    "income",
    "loan_amount",
    "dtir1",
    "Status",
    "Credit_Score"
FROM raw.raw_loans
WHERE "dtir1" > 50
ORDER BY "dtir1" DESC
LIMIT 20;


-- 6. INVESTIGATE ZERO OR NEGATIVE PROPERTY VALUES

SELECT
    COUNT(*) FILTER (
        WHERE "property_value" = 0
    ) AS zero_property_value,

    COUNT(*) FILTER (
        WHERE "property_value" < 0
    ) AS negative_property_value,

    COUNT(*) FILTER (
        WHERE "loan_amount" <= 0
    ) AS nonpositive_loan_amount

FROM raw.raw_loans;


-- 7. LOAN AMOUNT OUTLIER INVESTIGATION

SELECT
    MIN("loan_amount") AS minimum_loan,

    PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY "loan_amount")
        AS median_loan,

    PERCENTILE_CONT(0.95)
        WITHIN GROUP (ORDER BY "loan_amount")
        AS p95_loan,

    PERCENTILE_CONT(0.99)
        WITHIN GROUP (ORDER BY "loan_amount")
        AS p99_loan,

    MAX("loan_amount") AS maximum_loan

FROM raw.raw_loans;


-- 8. OUTLIER DISTRIBUTION BY LOAN STATUS

SELECT
    "Status",

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE "LTV" > 100
    ) AS high_ltv_loans,

    COUNT(*) FILTER (
        WHERE "dtir1" > 50
    ) AS high_dti_loans,

    COUNT(*) FILTER (
        WHERE "rate_of_interest" = 0
    ) AS zero_rate_loans

FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 9. FINAL ANOMALY SUMMARY

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "LTV" > 100
           OR "dtir1" > 50
           OR "rate_of_interest" = 0
    ) AS records_with_at_least_one_flag,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "LTV" > 100
               OR "dtir1" > 50
               OR "rate_of_interest" = 0
        ) / COUNT(*),
        2
    ) AS flagged_record_percentage

FROM raw.raw_loans;


-- ============================================================
-- END OF OUTLIER INVESTIGATION
-- ============================================================
