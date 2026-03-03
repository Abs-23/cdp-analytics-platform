/*
===========================================================================
Script      : 07_gold_segments
Layer       : Gold
Author      : Abhishek Siriki
Created     : 03-02-2026
Version     : 1.0
Description : Creates all four customer segment tables using CTAS.
              Segments are derived from gold.report_customers and are
              designed for activation via Hightouch into marketing tools.
              Each segment has clean, non-overlapping business rules.
---------------------------------------------------------------------------
Dependencies: 01_setup, 02_bronze_ddl, 03_bronze_ingestion,
              04_ddl_silver, 05_transform_silver, 06_gold_reports
Run Order   : Execute after 06_gold_reports
===========================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA gold;


-- ===========================================================================
-- TABLE 1 : SEGMENT_HIGH_VALUE
-- SOURCE   : gold.report_customers
-- PURPOSE  : Identifies the top 20% of customers by total revenue spent.
--            These are VIP customers — highest priority for retention,
--            loyalty programs, and exclusive offers.
-- RULE     : Customer falls in the top 20th percentile of total_revenue
-- ===========================================================================

CREATE OR REPLACE TABLE gold.segment_high_value AS

WITH revenue_percentiles AS (
    SELECT
        customer_id,
        full_name,
        email,
        age_group,
        gender,
        city,
        state,
        country,
        total_orders,
        total_revenue,
        avg_order_value,
        total_items_purchased,
        total_returns,
        favourite_category,
        last_order_date,
        days_since_last_order,
        NTILE(5) OVER (
            ORDER BY total_revenue DESC
        )                                       AS revenue_quintile
        -- NTILE(5) splits customers into 5 equal buckets
        -- Quintile 1 = top 20% spenders
    FROM gold.report_customers
    WHERE total_orders > 0  -- Only customers who have actually purchased
)

SELECT
    customer_id,
    full_name,
    email,
    age_group,
    gender,
    city,
    state,
    country,
    total_orders,
    total_revenue,
    avg_order_value,
    total_items_purchased,
    total_returns,
    favourite_category,
    last_order_date,
    days_since_last_order,
    'High Value'                                AS segment,
    CURRENT_TIMESTAMP()                         AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                         AS source_system

FROM revenue_percentiles
WHERE revenue_quintile = 1;


SELECT COUNT(*) FROM gold.segment_high_value;-- Verify


-- ===========================================================================
-- TABLE 2 : SEGMENT_CHURN_RISK
-- SOURCE   : gold.report_customers
-- PURPOSE  : Identifies customers showing early signs of disengagement.
--            These customers have purchased before but have gone quiet
--            within the last 90 days. Early intervention is critical.
-- RULE     : At least 1 order AND days_since_last_order <= 90
-- ===========================================================================

CREATE OR REPLACE TABLE gold.segment_churn_risk AS

SELECT
    customer_id,
    full_name,
    email,
    age_group,
    gender,
    city,
    state,
    country,
    total_orders,
    total_revenue,
    avg_order_value,
    total_items_purchased,
    total_returns,
    favourite_category,
    last_order_date,
    days_since_last_order,
    'Churn Risk'                                AS segment,
    CURRENT_TIMESTAMP()                         AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                         AS source_system

FROM gold.report_customers
WHERE total_orders > 0
  AND days_since_last_order <= 90;


SELECT COUNT(*) FROM gold.segment_churn_risk;-- Verify


-- ===========================================================================
-- TABLE 3 : SEGMENT_WIN_BACK
-- SOURCE   : gold.report_customers
-- PURPOSE  : Identifies lapsed customers who were once active but have
--            gone significantly quiet. Harder to re-engage than churn
--            risk but still worth targeting with win-back campaigns.
-- RULE     : At least 1 order AND days_since_last_order BETWEEN 91 AND 180
--            Explicitly excludes churn risk segment — no overlap
-- ===========================================================================

CREATE OR REPLACE TABLE gold.segment_win_back AS

SELECT
    customer_id,
    full_name,
    email,
    age_group,
    gender,
    city,
    state,
    country,
    total_orders,
    total_revenue,
    avg_order_value,
    total_items_purchased,
    total_returns,
    favourite_category,
    last_order_date,
    days_since_last_order,
    'Win Back'                                  AS segment,
    CURRENT_TIMESTAMP()                         AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                         AS source_system

FROM gold.report_customers
WHERE total_orders > 0
  AND days_since_last_order BETWEEN 91 AND 180;


SELECT COUNT(*) FROM gold.segment_win_back;-- Verify


-- ===========================================================================
-- TABLE 4 : SEGMENT_ONE_TIME_BUYERS
-- SOURCE   : gold.report_customers
-- PURPOSE  : Identifies customers who purchased exactly once and never
--            returned an item. High conversion potential — these customers
--            already trust the brand but haven't been brought back yet.
-- RULE     : Exactly 1 order AND total_returns = 0
-- ===========================================================================

CREATE OR REPLACE TABLE gold.segment_one_time_buyers AS

SELECT
    customer_id,
    full_name,
    email,
    age_group,
    gender,
    city,
    state,
    country,
    total_orders,
    total_revenue,
    avg_order_value,
    total_items_purchased,
    total_returns,
    favourite_category,
    last_order_date,
    days_since_last_order,
    'One Time Buyer'                            AS segment,
    CURRENT_TIMESTAMP()                         AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                         AS source_system

FROM gold.report_customers
WHERE total_orders = 1
  AND total_returns = 0;

SELECT COUNT(*) FROM gold.segment_one_time_buyers; -- Verify

