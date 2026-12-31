-- ============================================================================
-- 02_silver_epidemiology_star_schema.sql
-- Purpose: Deduplicate, standardize, and build Star Schema Dimension and Fact
--          tables for Global Disease Surveillance & Response Economics.
-- ============================================================================

-- 1. Dimension: Date (24 Months: Jan 2025 - Dec 2026)
CREATE OR REPLACE TABLE workspace.health_silver.dim_date AS
WITH months AS (
  SELECT explode(sequence(DATE '2025-01-01', DATE '2026-12-01', INTERVAL 1 MONTH)) AS month_start
)
SELECT
  CAST(DATE_FORMAT(month_start, 'yyyyMM') AS INT) AS month_key,
  month_start,
  YEAR(month_start) AS calendar_year,
  DATE_FORMAT(month_start, 'yyyy-MM') AS year_month,
  DATE_FORMAT(month_start, 'MMM yyyy') AS month_label,
  CONCAT('Q', QUARTER(month_start)) AS quarter
FROM months;

-- 2. Dimension: Country & Continent (24 Countries)
CREATE OR REPLACE TABLE workspace.health_silver.dim_country AS
SELECT
  TRIM(country_code) AS country_code,
  CASE 
    WHEN UPPER(TRIM(country_name)) = 'USA' THEN 'USA'
    ELSE INITCAP(TRIM(country_name))
  END AS country_name,
  TRIM(continent) AS continent,
  population,
  healthcare_readiness_score
FROM workspace.health_bronze.raw_country_demographics;

-- 3. Dimension: Infectious Disease Profiles (6 Diseases)
CREATE OR REPLACE TABLE workspace.health_silver.dim_disease AS
SELECT
  TRIM(disease_id) AS disease_id,
  TRIM(disease_name) AS disease_name,
  TRIM(transmission_vector) AS transmission_vector,
  baseline_cfr,
  TRIM(severity_tier) AS severity_tier
FROM workspace.health_bronze.raw_disease_profiles;

-- 4. Fact: Deduplicated Disease Surveillance Reports
CREATE OR REPLACE TABLE workspace.health_silver.fact_disease_surveillance AS
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY report_id ORDER BY _ingested_at DESC) AS rn
  FROM workspace.health_bronze.raw_surveillance_reports
)
SELECT
  report_id,
  report_date,
  CAST(DATE_FORMAT(report_date, 'yyyyMM') AS INT) AS month_key,
  TRIM(country_code) AS country_code,
  TRIM(disease_id) AS disease_id,
  newly_confirmed_cases,
  COALESCE(recovered_cases, CAST(FLOOR(newly_confirmed_cases * 0.80) AS INT)) AS recovered_cases,
  fatalities,
  hospitalized_patients
FROM dedup
WHERE rn = 1;

-- 5. Fact: Deduplicated Response Expenditures & Fleet Assets
CREATE OR REPLACE TABLE workspace.health_silver.fact_response_expenditures AS
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY expenditure_id ORDER BY _ingested_at DESC) AS rn
  FROM workspace.health_bronze.raw_response_expenditures
)
SELECT
  expenditure_id,
  disbursement_date,
  CAST(DATE_FORMAT(disbursement_date, 'yyyyMM') AS INT) AS month_key,
  TRIM(country_code) AS country_code,
  TRIM(disease_id) AS disease_id,
  TRIM(funding_source) AS funding_source,
  TRIM(deployment_asset_category) AS deployment_asset_category,
  units_deployed,
  expenditure_usd
FROM dedup
WHERE rn = 1;
