
-- ============================================================
-- MORTGAGE CREDIT RISK ANALYTICS
-- STEP 13: MISSINGNESS PATTERN ANALYSIS
-- ============================================================


-- 1. MISSINGNESS RATE BY LOAN STATUS

SELECT
    "Status",
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property_value,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "property_value" IS NULL
        ) / COUNT(*), 2
    ) AS property_missing_percentage,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "income" IS NULL
        ) / COUNT(*), 2
    ) AS income_missing_percentage

FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 2. PROPERTY VALUE MISSINGNESS BY CATEGORICAL VARIABLES

SELECT
    dimension,
    category,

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

CROSS JOIN LATERAL (
    VALUES
        ('construction_type',
            COALESCE("construction_type"::TEXT, '<NULL>')),

        ('occupancy_type',
            COALESCE("occupancy_type"::TEXT, '<NULL>')),

        ('loan_type',
            COALESCE("loan_type"::TEXT, '<NULL>')),

        ('loan_purpose',
            COALESCE("loan_purpose"::TEXT, '<NULL>')),

        ('Region',
            COALESCE("Region"::TEXT, '<NULL>')),

        ('Security_Type',
            COALESCE("Security_Type"::TEXT, '<NULL>')),

        ('credit_type',
            COALESCE("credit_type"::TEXT, '<NULL>')),

        ('business_or_commercial',
            COALESCE("business_or_commercial"::TEXT, '<NULL>')),

        ('co-applicant_credit_type',
            COALESCE("co-applicant_credit_type"::TEXT, '<NULL>')),

        ('Gender',
            COALESCE("Gender"::TEXT, '<NULL>'))

) AS dimensions(dimension, category)

GROUP BY dimension, category

HAVING COUNT(*) >= 100

ORDER BY dimension, missing_percentage DESC;


-- 3. INCOME MISSINGNESS BY CATEGORICAL VARIABLES

SELECT
    dimension,
    category,

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "income" IS NULL
        ) / COUNT(*), 2
    ) AS missing_percentage

FROM raw.raw_loans

CROSS JOIN LATERAL (
    VALUES
        ('construction_type',
            COALESCE("construction_type"::TEXT, '<NULL>')),

        ('occupancy_type',
            COALESCE("occupancy_type"::TEXT, '<NULL>')),

        ('loan_type',
            COALESCE("loan_type"::TEXT, '<NULL>')),

        ('loan_purpose',
            COALESCE("loan_purpose"::TEXT, '<NULL>')),

        ('Region',
            COALESCE("Region"::TEXT, '<NULL>')),

        ('Security_Type',
            COALESCE("Security_Type"::TEXT, '<NULL>')),

        ('credit_type',
            COALESCE("credit_type"::TEXT, '<NULL>')),

        ('business_or_commercial',
            COALESCE("business_or_commercial"::TEXT, '<NULL>')),

        ('co-applicant_credit_type',
            COALESCE("co-applicant_credit_type"::TEXT, '<NULL>')),

        ('Gender',
            COALESCE("Gender"::TEXT, '<NULL>'))

) AS dimensions(dimension, category)

GROUP BY dimension, category

HAVING COUNT(*) >= 100

ORDER BY dimension, missing_percentage DESC;


-- 4. MISSING PROPERTY VALUE BY YEAR

SELECT
    year,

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

GROUP BY year

ORDER BY year;


-- 5. COMBINED MISSINGNESS PATTERNS BY STATUS

SELECT
    "Status",

    CASE
        WHEN "income" IS NULL
             AND "property_value" IS NULL
            THEN 'Both Missing'

        WHEN "income" IS NULL
            THEN 'Income Missing Only'

        WHEN "property_value" IS NULL
            THEN 'Property Value Missing Only'

        WHEN "income" = 0
            THEN 'Zero Income Only'

        ELSE 'Neither Missing nor Zero'
    END AS missingness_pattern,

    COUNT(*) AS record_count,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (PARTITION BY "Status"),
        2
    ) AS percentage_within_status

FROM raw.raw_loans

GROUP BY
    "Status",
    missingness_pattern

ORDER BY
    "Status",
    record_count DESC;


-- 6. INVESTIGATE RECORDS WITH MISSING PROPERTY VALUES

SELECT
    "ID",
    "Status",
    "loan_type",
    "loan_purpose",
    "occupancy_type",
    "construction_type",
    "Region",
    "income",
    "loan_amount",
    "property_value"

FROM raw.raw_loans

WHERE "property_value" IS NULL

ORDER BY "Status", "ID"

LIMIT 25;


-- 7. INVESTIGATE ZERO-INCOME RECORDS

SELECT
    "ID",
    "Status",
    "loan_type",
    "loan_purpose",
    "occupancy_type",
    "construction_type",
    "Region",
    "income",
    "loan_amount",
    "property_value"

FROM raw.raw_loans

WHERE "income" = 0

ORDER BY "Status", "ID"

LIMIT 25;


-- 8. FINAL MISSINGNESS PATTERN SUMMARY

SELECT
    "Status",

    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
    ) AS missing_property,

    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,

    COUNT(*) FILTER (
        WHERE "income" = 0
    ) AS zero_income,

    COUNT(*) FILTER (
        WHERE "property_value" IS NULL
           OR "income" IS NULL
           OR "income" = 0
    ) AS records_needing_review

FROM raw.raw_loans

GROUP BY "Status"

ORDER BY "Status";


-- ============================================================
-- END OF MISSINGNESS PATTERN ANALYSIS
-- ============================================================
