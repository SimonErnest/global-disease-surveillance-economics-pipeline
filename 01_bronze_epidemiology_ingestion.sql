-- ============================================================================
-- 01_bronze_epidemiology_ingestion.sql
-- Purpose: Ingest high-volume 24-month global disease surveillance logs
--          and emergency response logistics/asset expenditures across
--          24 countries, 5 continents, and 6 infectious diseases.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.health_bronze;
CREATE SCHEMA IF NOT EXISTS workspace.health_silver;
CREATE SCHEMA IF NOT EXISTS workspace.health_gold;

-- 1. Bronze Country Master (24 Countries across 5 Continents)
CREATE OR REPLACE TABLE workspace.health_bronze.raw_country_demographics AS
SELECT * FROM VALUES
  -- Africa (5)
  ('KEN', '  kenya ',        'Africa',        56000000, 62.5),
  ('ETH', 'Ethiopia',        'Africa',       129000000, 54.0),
  ('EGY', 'Egypt',           'Africa',       114000000, 71.0),
  ('NGA', 'Nigeria',         'Africa',       228000000, 56.5),
  ('ZAF', 'South Africa',    'Africa',        61000000, 74.0),
  -- South America (5)
  ('BRA', '  brazil ',       'South America', 217000000, 78.5),
  ('ARG', 'Argentina',       'South America',  46000000, 80.0),
  ('COL', 'Colombia',        'South America',  52000000, 75.5),
  ('PER', 'Peru',            'South America',  34000000, 70.0),
  ('CHL', 'Chile',           'South America',  20000000, 83.0),
  -- North & Central America (5)
  ('USA', 'USA',             'North America', 336000000, 89.0),
  ('CAN', 'Canada',          'North America',  40000000, 91.0),
  ('MEX', 'Mexico',          'North America', 130000000, 76.0),
  ('HND', 'Honduras',        'North America',  10500000, 61.0),
  ('CRI', 'Costa Rica',      'North America',   5200000, 82.0),
  -- Europe (5)
  ('GBR', 'United Kingdom',  'Europe',         68000000, 90.0),
  ('DEU', 'Germany',         'Europe',         84000000, 92.5),
  ('FRA', 'France',          'Europe',         68000000, 91.5),
  ('ESP', 'Spain',           'Europe',         48000000, 89.5),
  ('ITA', 'Italy',           'Europe',         59000000, 88.5),
  -- Asia (4)
  ('IND', 'India',           'Asia',         1440000000, 69.0),
  ('JPN', 'Japan',           'Asia',          124000000, 94.0),
  ('IDN', 'Indonesia',       'Asia',          279000000, 68.0),
  ('THA', 'Thailand',        'Asia',           72000000, 79.0)
AS c(country_code, country_name, continent, population, healthcare_readiness_score);

-- 2. Bronze Disease Catalog (6 Global Pathogens)
CREATE OR REPLACE TABLE workspace.health_bronze.raw_disease_profiles AS
SELECT * FROM VALUES
  ('DIS-01', 'Dengue Hemorrhagic Fever', 'Vector-Borne (Mosquito)', 0.018, 'High'),
  ('DIS-02', 'Avian Influenza H5N1',     'Airborne / Zoonotic',     0.065, 'Critical'),
  ('DIS-03', 'Cholera Outbreak Strain',  'Waterborne',              0.024, 'Moderate'),
  ('DIS-04', 'Mpox Clade Ib',            'Direct Contact',          0.032, 'High'),
  ('DIS-05', 'Rift Valley Fever',        'Vector / Livestock',      0.045, 'High'),
  ('DIS-06', 'Drug-Resistant Typhoid',   'Food & Waterborne',       0.021, 'Moderate')
AS d(disease_id, disease_name, transmission_vector, baseline_cfr, severity_tier);

-- 3. Bronze Epidemiological Surveillance Reports (6,000+ rows across 24 months)
CREATE OR REPLACE TABLE workspace.health_bronze.raw_surveillance_reports AS
WITH seq_gen AS (
  SELECT explode(sequence(1, 6000)) AS seq_id
),
country_lookup AS (
  SELECT country_code, ROW_NUMBER() OVER (ORDER BY country_code) - 1 AS c_idx
  FROM workspace.health_bronze.raw_country_demographics
),
base_reports AS (
  SELECT
    CONCAT('SURV-', LPAD(CAST(s.seq_id AS STRING), 6, '0')) AS report_id,
    DATE_ADD(DATE '2025-01-01', CAST(MOD(s.seq_id * 23, 730) AS INT)) AS report_date,
    c.country_code,
    CONCAT('DIS-0', CAST(MOD(s.seq_id * 7, 6) + 1 AS STRING)) AS disease_id,
    CAST(MOD(s.seq_id * 37, 850) + 25 AS INT) AS newly_confirmed_cases,
    CASE
      WHEN MOD(s.seq_id, 17) = 0 THEN NULL
      ELSE CAST(FLOOR((MOD(s.seq_id * 37, 850) + 25) * (0.78 + (MOD(s.seq_id, 15) * 0.01))) AS INT)
    END AS recovered_cases,
    CAST(FLOOR((MOD(s.seq_id * 37, 850) + 25) * (0.01 + (MOD(s.seq_id, 6) * 0.008))) AS INT) AS fatalities,
    CAST(MOD(s.seq_id * 13, 180) + 10 AS INT) AS hospitalized_patients,
    CURRENT_TIMESTAMP() AS _ingested_at
  FROM seq_gen s
  INNER JOIN country_lookup c
    ON MOD(s.seq_id * 11, 24) = c.c_idx
)
SELECT * FROM base_reports
UNION ALL
-- Inject 50 duplicate surveillance records to clean in Silver
SELECT * FROM base_reports WHERE report_id <= 'SURV-000050';

-- 4. Bronze Outbreak Response Expenditures & Logistics Fleet Deployment (4,800+ rows)
CREATE OR REPLACE TABLE workspace.health_bronze.raw_response_expenditures AS
WITH exp_seq AS (
  SELECT explode(sequence(1, 4800)) AS seq_id
),
country_lookup AS (
  SELECT country_code, ROW_NUMBER() OVER (ORDER BY country_code) - 1 AS c_idx
  FROM workspace.health_bronze.raw_country_demographics
),
base_expenditures AS (
  SELECT
    CONCAT('FIN-', LPAD(CAST(e.seq_id AS STRING), 6, '0')) AS expenditure_id,
    DATE_ADD(DATE '2025-01-01', CAST(MOD(e.seq_id * 29, 730) AS INT)) AS disbursement_date,
    c.country_code,
    CONCAT('DIS-0', CAST(MOD(e.seq_id * 5, 6) + 1 AS STRING)) AS disease_id,
    CASE MOD(e.seq_id, 5)
      WHEN 0 THEN 'WHO Emergency Response Fund'
      WHEN 1 THEN 'National Ministry of Health Budget'
      WHEN 2 THEN 'World Bank Pandemic Facility'
      WHEN 3 THEN 'Global Humanitarian & NGO Coalition'
      ELSE        'Regional Development Bank Grant'
    END AS funding_source,
    CASE MOD(e.seq_id, 6)
      WHEN 0 THEN 'Medical Airlift & Cargo Aeroplanes'
      WHEN 1 THEN 'Emergency Ambulances & 4x4 Fleet'
      WHEN 2 THEN 'Mobile Field Hospitals & ICU Beds'
      WHEN 3 THEN 'Vaccine Cold-Chain & Lab Diagnostics'
      WHEN 4 THEN 'Vector Control & Water Sanitation'
      ELSE        'Frontline Rapid-Response Personnel'
    END AS deployment_asset_category,
    CASE MOD(e.seq_id, 6)
      WHEN 0 THEN CAST(MOD(e.seq_id, 4) + 1 AS INT)        -- 1 to 4 aircraft charters/rotations
      WHEN 1 THEN CAST(MOD(e.seq_id, 18) + 3 AS INT)       -- 3 to 20 ambulances/4x4 vehicles
      WHEN 2 THEN CAST(MOD(e.seq_id, 5) + 1 AS INT)        -- 1 to 5 mobile clinics
      ELSE        CAST(MOD(e.seq_id, 40) + 10 AS INT)      -- 10 to 49 supply pallets/teams
    END AS units_deployed,
    CASE MOD(e.seq_id, 6)
      WHEN 0 THEN CAST((MOD(e.seq_id, 4) + 1) * 420000.00 AS DECIMAL(14,2)) -- Aeroplanes/airlift ($420k/unit)
      WHEN 1 THEN CAST((MOD(e.seq_id, 18) + 3) * 68000.00 AS DECIMAL(14,2)) -- Ambulances/4x4s ($68k/unit)
      WHEN 2 THEN CAST((MOD(e.seq_id, 5) + 1) * 310000.00 AS DECIMAL(14,2)) -- Field hospitals ($310k/unit)
      WHEN 3 THEN CAST((MOD(e.seq_id, 40) + 10) * 18500.00 AS DECIMAL(14,2))-- Cold-chain/labs
      WHEN 4 THEN CAST((MOD(e.seq_id, 40) + 10) * 12000.00 AS DECIMAL(14,2))-- Vector control
      ELSE        CAST((MOD(e.seq_id, 40) + 10) * 24000.00 AS DECIMAL(14,2))-- Rapid response teams
    END AS expenditure_usd,
    CURRENT_TIMESTAMP() AS _ingested_at
  FROM exp_seq e
  INNER JOIN country_lookup c
    ON MOD(e.seq_id * 13, 24) = c.c_idx
)
SELECT * FROM base_expenditures
UNION ALL
-- Inject 40 duplicate financial records to clean in Silver
SELECT * FROM base_expenditures WHERE expenditure_id <= 'FIN-000040';
