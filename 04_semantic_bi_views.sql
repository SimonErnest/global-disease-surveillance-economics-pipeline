-- ============================================================================
-- 04_semantic_bi_views.sql
-- Purpose: Create governed Unity Catalog Metric View and BI Scorecard View
--          for Global Disease Surveillance & Response Economics.
-- ============================================================================

-- 1. Governed Unity Catalog Metric View
CREATE OR REPLACE VIEW workspace.health_gold.global_health_kpi_metrics
WITH METRICS
LANGUAGE YAML
AS $$
  version: 1.1
  source: workspace.health_gold.gold_continental_outbreak_economics
  dimensions:
    - name: Year Month
      expr: year_month
    - name: Calendar Year
      expr: calendar_year
    - name: Quarter
      expr: quarter
    - name: Continent
      expr: continent
    - name: Country
      expr: country_name
    - name: Disease
      expr: disease_name
    - name: Transmission Vector
      expr: transmission_vector
    - name: Severity Tier
      expr: severity_tier
  measures:
    - name: Confirmed Cases
      expr: SUM(confirmed_cases)
    - name: Recovered Cases
      expr: SUM(recovered_cases)
    - name: Total Fatalities
      expr: SUM(total_fatalities)
    - name: Case Fatality Rate Pct
      expr: (SUM(total_fatalities) / NULLIF(SUM(confirmed_cases), 0)) * 100
    - name: Recovery Rate Pct
      expr: (SUM(recovered_cases) / NULLIF(SUM(confirmed_cases), 0)) * 100
    - name: Total Response Spend
      expr: SUM(total_response_spend_usd)
    - name: Aeroplane Airlift Spend
      expr: SUM(aeroplane_airlift_spend_usd)
    - name: Vehicle Fleet Spend
      expr: SUM(vehicle_fleet_spend_usd)
    - name: Aeroplanes Deployed
      expr: SUM(aeroplanes_deployed)
    - name: Vehicles Deployed
      expr: SUM(vehicles_deployed)
    - name: Spend Per Case
      expr: SUM(total_response_spend_usd) / NULLIF(SUM(confirmed_cases), 0)
$$;

-- 2. BI View: Continental Outbreak & Fleet Expenditure Scorecard
CREATE OR REPLACE VIEW workspace.health_gold.vw_bi_continental_logistics_scorecard AS
SELECT
  continent AS `Continent`,
  country_name AS `Country`,
  SUM(confirmed_cases) AS `Confirmed Cases`,
  SUM(total_fatalities) AS `Fatalities`,
  ROUND((SUM(total_fatalities) / NULLIF(SUM(confirmed_cases), 0)) * 100, 2) AS `CFR (%)`,
  SUM(vehicles_deployed) AS `Ambulances & 4x4s`,
  SUM(aeroplanes_deployed) AS `Airlift Aeroplanes`,
  SUM(total_response_spend_usd) AS `Total Response Spend ($)`,
  ROUND(SUM(total_response_spend_usd) / NULLIF(SUM(confirmed_cases), 0), 2) AS `Spend / Case ($)`
FROM workspace.health_gold.gold_continental_outbreak_economics
GROUP BY continent, country_name
ORDER BY `Total Response Spend ($)` DESC;
