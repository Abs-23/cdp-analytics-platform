# CDP Analytics Platform

A production-grade **Customer Data Platform (CDP)** pipeline built on Snowflake — simulating how a real e-commerce company collects, unifies, segments, and activates customer data.

> Built using the **TheLook eCommerce** dataset — 3.3 million records across 7 tables.

---

## Key Features

- **Medallion Architecture** — Bronze, Silver, and Gold layers with strict separation of concerns
- **Identity Resolution** — Anonymous visitor events linked to known customers via session-based matching
- **Customer Segmentation** — High Value, Churn Risk, Win Back, and One-Time Buyer segments built on business rules
- **360° Customer View** — Unified customer profile combining identity, demographics, and purchase KPIs
- **Product Performance Reporting** — Revenue, margins, and units sold per product
- **dbt Integration** — SQL models with lineage tracking, automated testing, and auto-generated documentation
- **AI-Powered Insights** — Natural language querying of Gold layer via Google Gemini API *(coming soon)*
- **Marketing Activation** — Customer segments pushed to Google Sheets via Hightouch Reverse ETL *(coming soon)*

---

## Tech Stack

| Tool | Purpose |
|---|---|
| Snowflake | Data warehouse — storage, transformation, analysis |
| SQL | Primary transformation language |
| dbt | Data modeling, testing, and documentation |
| Python | Gemini AI integration |
| Google Gemini API | Natural language data querying |
| Hightouch | Reverse ETL — segment activation |
| GitHub | Version control |

---

## Architecture

```
TheLook CSV Files (7 files)
        ↓
Snowflake Internal Stage
        ↓
Bronze Layer   →   Raw ingestion, no transformations
        ↓
Silver Layer   →   Cleaned, unified, identity resolved
        ↓
Gold Layer     →   Segments, KPIs, business-ready reports
        ↓
dbt Models     →   Lineage, testing, documentation
        ↓
Gemini AI      →   Natural language insights
        ↓
Hightouch      →   Activate segments → Google Sheets
```

---

## Progress

### ✅ Completed

**Environment Setup**
- Dedicated Snowflake role, warehouse, database, and schemas
- Least privilege applied — ACCOUNTADMIN never used for operations
- X-SMALL warehouse with 60s auto-suspend for cost efficiency

**Bronze Layer**
- 7 raw ingestion tables mirroring source structure exactly
- Audit columns on every table (`dwh_load_timestamp`, `source_system`)
- All 3,334,874 records loaded and verified

**Silver Layer**
- Full NULL analysis and data profiling across all 7 tables
- Columns renamed to consistent professional conventions
- Identity Resolution on events — 1,125,671 anonymous events resolved via `session_id`
- Derived columns: `full_name`, `age_group`, `is_sold`, `is_anonymous`
- Products enriched with distribution center name
- Zero row loss across all 6 Silver tables

**Gold Layer**

| Table | Description | Rows |
|---|---|---|
| `report_customers` | 360° customer view with purchase KPIs | 76,091 |
| `report_products` | Product performance and profit margins | 29,120 |
| `segment_high_value` | Top 20% spenders — VIP customers | 12,195 |
| `segment_churn_risk` | Inactive ≤ 90 days — early intervention | 16,194 |
| `segment_win_back` | Inactive 91–180 days — lapsed customers | 8,739 |
| `segment_one_time_buyers` | Bought once, never returned | 34,103 |

---

### 🟡 In Progress

**dbt Migration**
- dbt-snowflake connected to Snowflake
- Three-layer model structure initialised: `staging`, `intermediate`, `marts`
- Staging models in development

---

### ⏳ Coming Next

- **Gemini AI Layer** — natural language querying of Gold segments
- **Hightouch Activation** — push segments to Google Sheets

---

## Repository Structure

```
cdp-analytics-platform/
│
├── 01_setup/
│     └── 01_setup.sql                    ✅
│
├── 02_bronze_layer/
│     ├── 02_bronze_ddl.sql               ✅
│     └── 03_bronze_ingestion.sql         ✅
│
├── 03_silver_layer/
│     ├── 04_ddl_silver.sql               ✅
│     └── 05_transform_silver.sql         ✅
│
├── 04_gold_layer/
│     ├── 06_gold_reports.sql             ✅
│     └── 07_gold_segments.sql            ✅
│
├── cdp_analytics_dbt/                    🟡
│     ├── models/staging/
│     ├── models/intermediate/
│     └── models/marts/
│
├── 06_ai_layer/
│     └── gemini_insights.py              ⏳
│
└── 07_activation/
      └── hightouch_setup.md              ⏳
```

---

*Abhishek Siriki — 2026*
