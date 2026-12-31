# Global Epidemiological Surveillance & Outbreak Response Economics Pipeline

An end-to-end data engineering and business intelligence project built in **Databricks SQL** using the **Medallion Architecture** (`Bronze` → `Silver` → `Gold` → `Unity Catalog Metric View` → `AI/BI Dashboard` → `Databricks Genie`).

This pipeline models **24 months** (`2025-01` through `2026-12`) of global infectious disease spread and multi-million-dollar emergency response logistics across **24 countries on 5 continents** (including *Kenya*, *Ethiopia*, *Egypt*, *Nigeria*, *South Africa*, *Brazil*, *Argentina*, *Colombia*, *Peru*, *Chile*, *USA*, *Canada*, *Mexico*, *Honduras*, *Costa Rica*, *UK*, *Germany*, *France*, *Spain*, *Italy*, *India*, *Japan*, *Indonesia*, and *Thailand*) and **6 infectious diseases**. It tracks confirmed cases, recoveries, fatalities, and capital deployment across **medical airlift aeroplanes**, **emergency ambulance/4x4 fleets**, **mobile field hospitals**, and **vaccine cold-chain logistics**.

---

## 🏗️ Architecture & Data Flow

```mermaid
flowchart LR
    A[("Global Surveillance and Logistics Logs")] --> B["workspace.health_bronze (10,890+ Raw Records)"]
    B --> C["workspace.health_silver (Star Schema and Deduplication)"]
    C --> D1["workspace.health_gold.gold_continental_outbreak_economics"]
    C --> D2["workspace.health_gold.gold_funding_asset_sankey"]
    C --> D3["workspace.health_gold.gold_country_disease_scatter"]
    D1 --> E["workspace.health_gold.global_health_kpi_metrics (Metric View)"]
    E --> F1["Databricks AI/BI Dashboard (KPIs, Sankey, Scatter, Bars)"]
    D2 --> F1
    D3 --> F1
    E --> F2["Global Health Surveillance and Response Genie"]
    D2 --> F2
    D3 --> F2
```

---

## 📂 Repository Structure

| Script | Layer / Purpose | Description |
| :--- | :--- | :--- |
| `01_bronze_epidemiology_ingestion.sql` | **Bronze Layer** (`workspace.health_bronze`) | Creates schemas and ingests 10,890+ raw records spanning 24 countries, 6 diseases, 6,050 surveillance logs (with duplicate IDs and null recoveries), and 4,840 emergency response expenditure & fleet deployment records. |
| `02_silver_epidemiology_star_schema.sql` | **Silver Layer** (`workspace.health_silver`) | Standardizes country names, imputes null recoveries, deduplicates surveillance and expenditure logs via `ROW_NUMBER()`, and builds a Star Schema (`dim_date`, `dim_country`, `dim_disease`, `fact_disease_surveillance`, `fact_response_expenditures`). |
| `03_gold_epidemiology_marts.sql` | **Gold Layer** (`workspace.health_gold`) | Builds grain-aligned continental outbreak economics (`FULL OUTER JOIN` preventing double-counting), multi-stage Sankey capital/fleet flow tables, and a 24-country per-capita intensity vs. spend scatter matrix. |
| `04_semantic_bi_views.sql` | **Semantic & BI Layer** (`workspace.health_gold`) | Defines the governed **Unity Catalog Metric View** (`global_health_kpi_metrics`) and continental logistics scorecard (`vw_bi_continental_logistics_scorecard`) for BI and Genie consumption. |

---

## 📊 Key Metrics & AI/BI Dashboard Visuals

* **Executive KPI Counters:** Tracks **Confirmed Cases**, **Total Response Spend ($)**, **Aeroplane Airlift Spend ($)**, **Vehicle Fleet Spend ($)**, and **Case Fatality Rate (%)** across 24 months with interactive slicers for **Continent**, **Disease**, and **Calendar Year**.
* **Capital & Fleet Allocation Flow (Sankey Diagram):** Traces funding flows from global agencies (*WHO*, *World Bank*, *National Ministries*, *Humanitarian Coalitions*, *Regional Banks*) through deployment asset categories (*Medical Airlift & Cargo Aeroplanes*, *Emergency Ambulances & 4x4 Fleet*, *Mobile Field Hospitals*, *Vaccine Cold-Chain*) to each of the **5 continents**.
* **24-Month Continental Outbreak Trend (Bar Chart):** Tracks monthly confirmed cases across `2025-01` to `2026-12` broken down by **Continent**.
* **24-Country Outbreak Intensity vs. Response Spend (Scatter Plot):** Plots **Cases per 100k Population** against **Response Spend per Case ($)** across all **24 countries**, sized by total expenditure and colored by continent.
* **Continental Outbreak & Fleet Scorecard (Table):** Ranks all 24 countries by confirmed cases, fatalities, CFR (%), ambulances/4x4s deployed, airlift aeroplanes deployed, and total response spend.

---

## 📸 Dashboard Preview

> *Delete this line and drag-and-drop your Databricks AI/BI Dashboard screenshot right here!*

---

## 🤖 Self-Service Analytics with Databricks Genie

To support natural-language epidemiological and financial Q&A without metric drift, the **Global Health Surveillance and Response Genie** is connected directly to **`workspace.health_gold.global_health_kpi_metrics`**, **`workspace.health_gold.gold_funding_asset_sankey`**, and **`workspace.health_gold.gold_country_disease_scatter`**. Analysts and public health officials can query continental fleet deployments, airlift expenditures, and disease fatality rates in plain English.

> *Delete this line and drag-and-drop your Databricks Genie screenshot right here!*
