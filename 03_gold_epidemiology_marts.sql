-- ============================================================================
-- 03_gold_epidemiology_marts.sql
-- Purpose: Build grain-aligned Gold marts for Continental Outbreak Economics,
--          Sankey Capital/Fleet Flows, and Country Scatter Plot Analysis.
-- ============================================================================

-- 1. Gold Mart: Grain-Aligned Monthly Surveillance & Response Economics
CREATE OR REPLACE TABLE workspace.health_gold.gold_continental_outbreak_economics AS
WITH surv_agg AS (
  SELECT
    month_key,
    country_code,
    disease_id,
    COUNT(DISTINCT report_id) AS surveillance_reports,
    SUM(newly_confirmed_cases) AS confirmed_cases,
    SUM(recovered_cases) AS recovered_cases,
    SUM(fatalities) AS total_fatalities,
    SUM(hospitalized_patients) AS hospitalized_patients
  FROM workspace.health_silver.fact_disease_surveillance
  GROUP BY month_key, country_code, disease_id
),
exp_agg AS (
  SELECT
    month_key,
    country_code,
    disease_id,
    SUM(expenditure_usd) AS total_response_spend_usd,
    SUM(CASE WHEN deployment_asset_category = 'Medical Airlift & Cargo Aeroplanes' THEN expenditure_usd ELSE 0 END) AS aeroplane_airlift_spend_usd,
    SUM(CASE WHEN deployment_asset_category = 'Emergency Ambulances & 4x4 Fleet' THEN expenditure_usd ELSE 0 END) AS vehicle_fleet_spend_usd,
    SUM(CASE WHEN deployment_asset_category = 'Medical Airlift & Cargo Aeroplanes' THEN units_deployed ELSE 0 END) AS aeroplanes_deployed,
    SUM(CASE WHEN deployment_asset_category = 'Emergency Ambulances & 4x4 Fleet' THEN units_deployed ELSE 0 END) AS vehicles_deployed
  FROM workspace.health_silver.fact_response_expenditures
  GROUP BY month_key, country_code, disease_id
)
SELECT
  dt.month_key,
  dt.month_start,
  dt.calendar_year,
  dt.year_month,
  dt.quarter,
  c.continent,
  c.country_code,
  c.country_name,
  c.population,
  c.healthcare_readiness_score,
  d.disease_id,
  d.disease_name,
  d.transmission_vector,
  d.severity_tier,
  COALESCE(s.confirmed_cases, 0) AS confirmed_cases,
  COALESCE(s.recovered_cases, 0) AS recovered_cases,
  COALESCE(s.total_fatalities, 0) AS total_fatalities,
  COALESCE(s.hospitalized_patients, 0) AS hospitalized_patients,
  COALESCE(e.total_response_spend_usd, 0.00) AS total_response_spend_usd,
  COALESCE(e.aeroplane_airlift_spend_usd, 0.00) AS aeroplane_airlift_spend_usd,
  COALESCE(e.vehicle_fleet_spend_usd, 0.00) AS vehicle_fleet_spend_usd,
  COALESCE(e.aeroplanes_deployed, 0) AS aeroplanes_deployed,
  COALESCE(e.vehicles_deployed, 0) AS vehicles_deployed
FROM surv_agg s
FULL OUTER JOIN exp_agg e
  ON s.month_key = e.month_key
 AND s.country_code = e.country_code
 AND s.disease_id = e.disease_id
INNER JOIN workspace.health_silver.dim_date dt
  ON COALESCE(s.month_key, e.month_key) = dt.month_key
INNER JOIN workspace.health_silver.dim_country c
  ON COALESCE(s.country_code, e.country_code) = c.country_code
INNER JOIN workspace.health_silver.dim_disease d
  ON COALESCE(s.disease_id, e.disease_id) = d.disease_id;

-- 2. Gold Mart: Multi-Stage Sankey Flow (Funding Source -> Asset Category -> Continent)
CREATE OR REPLACE TABLE workspace.health_gold.gold_funding_asset_sankey AS
SELECT
  e.funding_source,
  e.deployment_asset_category,
  c.continent,
  c.country_name,
  d.disease_name,
  SUM(e.units_deployed) AS total_units_deployed,
  SUM(e.expenditure_usd) AS total_funding_usd
FROM workspace.health_silver.fact_response_expenditures e
INNER JOIN workspace.health_silver.dim_country c
  ON e.country_code = c.country_code
INNER JOIN workspace.health_silver.dim_disease d
  ON e.disease_id = d.disease_id
GROUP BY e.funding_source, e.deployment_asset_category, c.continent, c.country_name, d.disease_name;

-- 3. Gold Mart: 24-Country Outbreak Intensity vs. Response Spend Scatter Matrix
CREATE OR REPLACE TABLE workspace.health_gold.gold_country_disease_scatter AS
SELECT
  continent,
  country_code,
  country_name,
  population,
  healthcare_readiness_score,
  SUM(confirmed_cases) AS total_confirmed_cases,
  SUM(total_fatalities) AS total_fatalities,
  SUM(total_response_spend_usd) AS total_response_spend_usd,
  SUM(aeroplane_airlift_spend_usd + vehicle_fleet_spend_usd) AS fleet_and_airlift_spend_usd,
  SUM(vehicles_deployed) AS total_vehicles_deployed,
  SUM(aeroplanes_deployed) AS total_aeroplanes_deployed,
  ROUND((SUM(confirmed_cases) / CAST(population AS DOUBLE)) * 100000, 2) AS cases_per_100k_pop,
  ROUND(SUM(total_response_spend_usd) / NULLIF(SUM(confirmed_cases), 0), 2) AS spend_per_case_usd,
  ROUND((SUM(total_fatalities) / NULLIF(SUM(confirmed_cases), 0)) * 100, 2) AS case_fatality_rate_pct
FROM workspace.health_gold.gold_continental_outbreak_economics
GROUP BY continent, country_code, country_name, population, healthcare_readiness_score;
