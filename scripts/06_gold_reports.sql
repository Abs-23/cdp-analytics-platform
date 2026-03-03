/*
===========================================================================
Script      : 06_gold_reports
Layer       : Gold
Author      : Abhishek Siriki
Created     : 03-02-2026
Version     : 1.0
Description : Creates Gold layer report tables using CTAS (Create Table
              As Select). Builds the 360° customer report and product
              performance report from Silver layer tables.
              Gold tables are business-ready and feed dashboards,
              executive reporting, and Hightouch activation.
---------------------------------------------------------------------------
Dependencies: 01_setup, 02_bronze_ddl, 03_bronze_ingestion,
              04_ddl_silver, 05_transform_silver
Run Order   : Execute after 05_transform_silver
===========================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA gold;

CREATE OR REPLACE TABLE gold.report_customers AS

WITH customer_orders AS (
    SELECT
        o.user_id,
        COUNT(DISTINCT o.order_id)                          AS total_orders,
        SUM(oi.sale_price)                                  AS total_revenue,
        ROUND(SUM(oi.sale_price) / COUNT(DISTINCT o.order_id), 2)
                                                            AS avg_order_value,
        MIN(o.order_date)                                   AS first_order_date,
        MAX(o.order_date)                                   AS last_order_date,
        -- Reference date fixed to dataset max order date (2024-01-17)
        -- Using CURRENT_DATE() would make all customers appear inactive
        DATEDIFF('day', MAX(o.order_date), '2024-01-17'::DATE) AS days_since_last_order,
        SUM(o.num_of_items)                                 AS total_items_purchased,
        COUNT(DISTINCT CASE
            WHEN o.returned_at IS NOT NULL
            THEN o.order_id END)                            AS total_returns
    FROM silver.orders          o
    LEFT JOIN silver.order_items oi ON o.order_id = oi.order_id
    GROUP BY o.user_id
),

favourite_category AS (
    -- finidng the most purchased product category per customer
    SELECT
        user_id,
        product_category,
        category_order_count,
        ROW_NUMBER() OVER (
            PARTITION BY user_id
            ORDER BY category_order_count DESC
        )                                                   AS category_rank
    FROM (
        SELECT
            oi.user_id,
            p.category                                      AS product_category,
            COUNT(*)                                        AS category_order_count
        FROM silver.order_items     oi
        JOIN silver.products        p ON oi.product_id = p.product_id
        GROUP BY oi.user_id, p.category
    )
),

top_category AS (
    -- Using only the number 1 ranked category per customer
    SELECT user_id, product_category AS favourite_category
    FROM favourite_category
    WHERE category_rank = 1
)

SELECT
    -- Identity
    c.customer_id,
    c.full_name,
    c.email,
    c.gender,
    c.age,
    c.age_group,

    -- Location
    c.city,
    c.state,
    c.country,

    -- Acquisition
    c.traffic_source,
    c.created_at                                            AS account_created_at,

    -- Purchase KPIs
    COALESCE(co.total_orders, 0)                            AS total_orders,
    COALESCE(co.total_revenue, 0)                           AS total_revenue,
    COALESCE(co.avg_order_value, 0)                         AS avg_order_value,
    co.first_order_date,
    co.last_order_date,
    COALESCE(co.days_since_last_order, NULL)                AS days_since_last_order,
    COALESCE(co.total_items_purchased, 0)                   AS total_items_purchased,
    COALESCE(co.total_returns, 0)                           AS total_returns,

    -- Behavioural
    tc.favourite_category,

    -- Audit
    CURRENT_TIMESTAMP()                                     AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                                     AS source_system

FROM silver.customers           c
LEFT JOIN customer_orders       co  ON c.customer_id = co.user_id
LEFT JOIN top_category          tc  ON c.customer_id = tc.user_id;

SELECT COUNT(*) FROM gold.report_customers;


-- ===========================================================================
-- TABLE 2 : REPORT_PRODUCTS
-- SOURCE   : silver.products + silver.order_items
-- PURPOSE  : Product performance report. One row per product showing
--            revenue, units sold, average sale price, and profit margin.
--            Feeds executive reporting and supply chain decisions.
-- ===========================================================================

CREATE OR REPLACE TABLE gold.report_products AS

SELECT
    -- Identity
    p.product_id,
    p.product_name,
    p.brand,
    p.category,
    p.department,
    p.sku,
    p.distribution_center_name,

    -- Financials
    p.cost                                                  AS unit_cost,
    p.retail_price                                          AS unit_retail_price,

    -- Performance KPIs
    COUNT(oi.order_item_id)                                 AS total_units_sold,
    COALESCE(SUM(oi.sale_price), 0)                         AS total_revenue,
    COALESCE(ROUND(AVG(oi.sale_price), 2), 0)               AS avg_sale_price,

    -- Margin calculation
    COALESCE(
        ROUND((SUM(oi.sale_price) - (COUNT(oi.order_item_id) * p.cost))
        / NULLIF(SUM(oi.sale_price), 0) * 100, 2),
    0)                                                      AS profit_margin_pct,

    -- Audit
    CURRENT_TIMESTAMP()                                     AS dwh_load_timestamp,
    'THELOOK_ECOMMERCE'                                     AS source_system

FROM silver.products            p
LEFT JOIN silver.order_items    oi  ON p.product_id = oi.product_id
GROUP BY
    p.product_id,
    p.product_name,
    p.brand,
    p.category,
    p.department,
    p.sku,
    p.distribution_center_name,
    p.cost,
    p.retail_price;


SELECT COUNT(*) FROM gold.report_products;-- Verify