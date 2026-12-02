
-- ============================================================
-- PROJECT: MORTGAGE PORTFOLIO & CREDIT RISK ANALYTICS
-- STEP 03: CREATE RAW DATABASE TABLE
-- DATABASE: loan_analytics
-- ============================================================

-- 1. Create raw schema
CREATE SCHEMA IF NOT EXISTS raw;

-- 2. Create raw mortgage table
CREATE TABLE IF NOT EXISTS raw.raw_loans (

    "ID" BIGINT PRIMARY KEY,
    "year" INTEGER,
    "loan_limit" VARCHAR(20),
    "Gender" VARCHAR(30),
    "approv_in_adv" VARCHAR(30),
    "loan_type" VARCHAR(30),
    "loan_purpose" VARCHAR(30),
    "Credit_Worthiness" VARCHAR(30),
    "open_credit" VARCHAR(30),
    "business_or_commercial" VARCHAR(30),

    "loan_amount" NUMERIC(15,2),
    "rate_of_interest" NUMERIC(10,4),
    "Interest_rate_spread" NUMERIC(12,6),
    "Upfront_charges" NUMERIC(15,2),
    "term" NUMERIC(10,2),

    "Neg_ammortization" VARCHAR(30),
    "interest_only" VARCHAR(30),
    "lump_sum_payment" VARCHAR(30),

    "property_value" NUMERIC(15,2),
    "construction_type" VARCHAR(30),
    "occupancy_type" VARCHAR(30),
    "Secured_by" VARCHAR(30),
    "total_units" VARCHAR(30),

    "income" NUMERIC(15,2),
    "credit_type" VARCHAR(30),
    "Credit_Score" INTEGER,
    "co-applicant_credit_type" VARCHAR(30),
    "age" VARCHAR(30),
    "submission_of_application" VARCHAR(30),

    "LTV" NUMERIC(12,4),
    "Region" VARCHAR(30),
    "Security_Type" VARCHAR(30),
    "Status" SMALLINT,
    "dtir1" NUMERIC(10,2)

);

-- 3. Verify table creation
SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema = 'raw'
  AND table_name = 'raw_loans';
