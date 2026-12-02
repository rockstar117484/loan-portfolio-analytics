
-- ============================================================
-- STEP 7: MISSING VALUE INVESTIGATION
-- PROJECT: MORTGAGE CREDIT RISK ANALYTICS
-- ============================================================

-- 1. Missing values across all columns

SELECT
    column_name,
    missing_count,
    ROUND(
        100.0 * missing_count / total_records,
        2
    ) AS missing_percentage
FROM (
    SELECT
        COUNT(*) AS total_records,

        COUNT(*) FILTER (WHERE "year" IS NULL) AS year_missing,
        COUNT(*) FILTER (WHERE "loan_limit" IS NULL) AS loan_limit_missing,
        COUNT(*) FILTER (WHERE "Gender" IS NULL) AS gender_missing,
        COUNT(*) FILTER (WHERE "approv_in_adv" IS NULL) AS approval_missing,
        COUNT(*) FILTER (WHERE "loan_type" IS NULL) AS loan_type_missing,
        COUNT(*) FILTER (WHERE "loan_purpose" IS NULL) AS purpose_missing,
        COUNT(*) FILTER (WHERE "Credit_Worthiness" IS NULL) AS credit_worthiness_missing,
        COUNT(*) FILTER (WHERE "open_credit" IS NULL) AS open_credit_missing,
        COUNT(*) FILTER (WHERE "business_or_commercial" IS NULL) AS business_missing,
        COUNT(*) FILTER (WHERE "loan_amount" IS NULL) AS amount_missing,
        COUNT(*) FILTER (WHERE "rate_of_interest" IS NULL) AS interest_missing,
        COUNT(*) FILTER (WHERE "Interest_rate_spread" IS NULL) AS spread_missing,
        COUNT(*) FILTER (WHERE "Upfront_charges" IS NULL) AS charges_missing,
        COUNT(*) FILTER (WHERE "term" IS NULL) AS term_missing,
        COUNT(*) FILTER (WHERE "Neg_ammortization" IS NULL) AS neg_amortization_missing,
        COUNT(*) FILTER (WHERE "interest_only" IS NULL) AS interest_only_missing,
        COUNT(*) FILTER (WHERE "lump_sum_payment" IS NULL) AS lump_sum_missing,
        COUNT(*) FILTER (WHERE "property_value" IS NULL) AS property_missing,
        COUNT(*) FILTER (WHERE "construction_type" IS NULL) AS construction_missing,
        COUNT(*) FILTER (WHERE "occupancy_type" IS NULL) AS occupancy_missing,
        COUNT(*) FILTER (WHERE "Secured_by" IS NULL) AS secured_missing,
        COUNT(*) FILTER (WHERE "total_units" IS NULL) AS units_missing,
        COUNT(*) FILTER (WHERE "income" IS NULL) AS income_missing,
        COUNT(*) FILTER (WHERE "credit_type" IS NULL) AS credit_type_missing,
        COUNT(*) FILTER (WHERE "Credit_Score" IS NULL) AS score_missing,
        COUNT(*) FILTER (WHERE "co-applicant_credit_type" IS NULL) AS coapplicant_missing,
        COUNT(*) FILTER (WHERE "age" IS NULL) AS age_missing,
        COUNT(*) FILTER (WHERE "submission_of_application" IS NULL) AS submission_missing,
        COUNT(*) FILTER (WHERE "LTV" IS NULL) AS ltv_missing,
        COUNT(*) FILTER (WHERE "Region" IS NULL) AS region_missing,
        COUNT(*) FILTER (WHERE "Security_Type" IS NULL) AS security_missing,
        COUNT(*) FILTER (WHERE "Status" IS NULL) AS status_missing,
        COUNT(*) FILTER (WHERE "dtir1" IS NULL) AS dtir_missing

    FROM raw.raw_loans
) AS audit

CROSS JOIN LATERAL (
    VALUES
        ('year', year_missing),
        ('loan_limit', loan_limit_missing),
        ('Gender', gender_missing),
        ('approv_in_adv', approval_missing),
        ('loan_type', loan_type_missing),
        ('loan_purpose', purpose_missing),
        ('Credit_Worthiness', credit_worthiness_missing),
        ('open_credit', open_credit_missing),
        ('business_or_commercial', business_missing),
        ('loan_amount', amount_missing),
        ('rate_of_interest', interest_missing),
        ('Interest_rate_spread', spread_missing),
        ('Upfront_charges', charges_missing),
        ('term', term_missing),
        ('Neg_ammortization', neg_amortization_missing),
        ('interest_only', interest_only_missing),
        ('lump_sum_payment', lump_sum_missing),
        ('property_value', property_missing),
        ('construction_type', construction_missing),
        ('occupancy_type', occupancy_missing),
        ('Secured_by', secured_missing),
        ('total_units', units_missing),
        ('income', income_missing),
        ('credit_type', credit_type_missing),
        ('Credit_Score', score_missing),
        ('co-applicant_credit_type', coapplicant_missing),
        ('age', age_missing),
        ('submission_of_application', submission_missing),
        ('LTV', ltv_missing),
        ('Region', region_missing),
        ('Security_Type', security_missing),
        ('Status', status_missing),
        ('dtir1', dtir_missing)
) AS missing(column_name, missing_count)

ORDER BY missing_count DESC;


-- 2. Verify status values

SELECT
    "Status",
    COUNT(*) AS records
FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";


-- 3. Investigate missing income by loan status

SELECT
    "Status",
    COUNT(*) AS total_records,
    COUNT(*) FILTER (
        WHERE "income" IS NULL
    ) AS missing_income,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE "income" IS NULL
        ) / COUNT(*),
        2
    ) AS missing_income_percentage
FROM raw.raw_loans
GROUP BY "Status"
ORDER BY "Status";
