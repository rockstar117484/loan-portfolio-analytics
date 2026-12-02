
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 12: DEEP MISSINGNESS INVESTIGATION
-- ============================================================


-- 1. INVESTIGATE ZERO AND NEGATIVE INCOME

SELECT
    "Status",
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" = 0
    ) AS zero_income,

    COUNT(*) FILTER (
        WHERE "income" < 0
    ) AS negative_income,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "income" = 0
        ) / COUNT(*), 2
    ) AS zero_income_percentage

FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 2. PROPERTY VALUE MISSINGNESS BY LOAN STATUS

SELECT
    "Status",
    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_value,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "property_value" IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage

FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 3. COMBINED MISSINGNESS PATTERNS

SELECT
    CASE
        WHEN "income" IS NULL
             AND "property_value" IS NULL
            THEN 'Both Missing'

        WHEN "income" IS NULL
            THEN 'Income Missing Only'

        WHEN "property_value" IS NULL
            THEN 'Property Value Missing Only'

        ELSE 'Neither Missing'
    END AS missingness_pattern,

    COUNT(*) AS record_count,

    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage

FROM raw.raw_loans
GROUP BY 1
ORDER BY record_count DESC;


-- 4. PROPERTY VALUE MISSINGNESS BY CONSTRUCTION TYPE

SELECT
    "construction_type",

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_values,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "property_value" IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage

FROM raw.raw_loans
GROUP BY "construction_type"
ORDER BY missing_percentage DESC;


-- 5. PROPERTY VALUE MISSINGNESS BY OCCUPANCY TYPE

SELECT
    "occupancy_type",

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_values,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "property_value" IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage

FROM raw.raw_loans
GROUP BY "occupancy_type"
ORDER BY missing_percentage DESC;


-- 6. INCOME DISTRIBUTION AND ZERO VALUE INVESTIGATION

SELECT
    "Status",

    COUNT("income") AS available_records,

    COUNT(*) FILTER (
        WHERE "income" = 0
    ) AS zero_income_records,

    ROUND(AVG(NULLIF("income", 0)), 2)
        AS average_positive_income,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "income"
        )::NUMERIC,
        2
    ) AS median_income,

    ROUND(
        PERCENTILE_CONT(0.95)
        WITHIN GROUP (
            ORDER BY "income"
        )::NUMERIC,
        2
    ) AS p95_income

FROM raw.raw_loans
WHERE "income" IS NOT NULL
GROUP BY "Status"
ORDER BY "Status";


-- 7. PROPERTY VALUE DISTRIBUTION

SELECT
    "Status",

    COUNT("property_value") AS available_records,

    ROUND(AVG("property_value"), 2)
        AS average_property_value,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY "property_value"
        )::NUMERIC,
        2
    ) AS median_property_value,

    MIN("property_value") AS minimum_property_value,

    MAX("property_value") AS maximum_property_value

FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 8. CHECK INVALID FINANCIAL VALUES

SELECT
    COUNT(*) FILTER (
        WHERE "income" < 0
    ) AS negative_income,

    COUNT(*) FILTER (
        WHERE "loan_amount" <= 0
    ) AS invalid_loan_amount,

    COUNT(*) FILTER (
        WHERE "property_value" <= 0
    ) AS invalid_property_value,

    COUNT(*) FILTER (
        WHERE "Credit_Score" <= 0
    ) AS invalid_credit_score,

    COUNT(*) FILTER (
        WHERE "LTV" < 0
    ) AS negative_ltv,

    COUNT(*) FILTER (
        WHERE "dtir1" < 0
    ) AS negative_dti

FROM raw.raw_loans;


-- 9. FINAL INVESTIGATION SUMMARY

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    COUNT(*) FILTER (
        WHERE "income" = 0
    ) AS zero_income,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_value,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
           OR "property_value" IS NULL
    ) AS records_with_missing_financial_data,

    COUNT(*) FILTER (
        WHERE "income" = 0
           OR "property_value" IS NULL
    ) AS records_requiring_investigation

FROM raw.raw_loans;


-- ============================================================
-- END OF DEEP MISSINGNESS INVESTIGATION
-- ============================================================
