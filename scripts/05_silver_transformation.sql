/*
===========================================================================
Script      : 05_transform_silver
Layer       : Silver
Author      : Abhishek Siriki
Created     : 03-02-2026
Version     : 1.0
Description : Populates all Silver layer tables from Bronze sources.
              Applies cleaning, standardization, NULL handling, column
              renaming, derived columns, and CDP identity resolution
              on the events table.
---------------------------------------------------------------------------
Dependencies: 01_setup, 02_bronze_ddl, 03_bronze_ingestion, 04_ddl_silver
Run Order   : Execute after 04_ddl_silver
===========================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA silver;


-- ===========================================================================
-- TABLE 1 : CUSTOMERS
-- SOURCE   : bronze.raw_users
-- TRANSFORMS:
--   - Derive full_name from first_name + last_name
--   - Derive age_group from age (Teen / Adult / Senior)
--   - Replace NULL city   → 'Unknown'
--   - Replace NULL gender → 'Unknown'
-- ===========================================================================

INSERT INTO silver.customers (
    customer_id,
    first_name,
    last_name,
    full_name,
    email,
    age,
    age_group,
    gender,
    street_address,
    city,
    state,
    postal_code,
    country,
    latitude,
    longitude,
    traffic_source,
    created_at,
    dwh_load_timestamp,
    source_system
)
SELECT
    id                                                  AS customer_id,
    first_name,
    last_name,
    TRIM(first_name || ' ' || last_name)                AS full_name,
    email,
    age,

    -- Derive age group
    CASE
        WHEN age < 18               THEN 'Teen'
        WHEN age BETWEEN 18 AND 59  THEN 'Adult'
        WHEN age >= 60              THEN 'Senior'
        ELSE                             'Unknown'
    END                                                 AS age_group,

    COALESCE(gender, 'Unknown')                         AS gender,
    street_address,
    COALESCE(city, 'Unknown')                           AS city,
    state,
    postal_code,
    country,
    latitude,
    longitude,
    traffic_source,
    created_at,
    CURRENT_TIMESTAMP()                                 AS dwh_load_timestamp,
    source_system

FROM bronze.raw_users;

SELECT COUNT(*) FROM silver.customers;-- Verify


-- ===========================================================================
-- TABLE 2 : EVENTS
-- SOURCE   : bronze.raw_events
-- TRANSFORMS:
--   - Identity Resolution: backfill NULL user_id using session_id
--   - Derive is_anonymous flag — TRUE if user_id was NULL after resolution
--   - Replace NULL city → 'Unknown'
--   - Rename created_at → event_timestamp
-- ===========================================================================

INSERT INTO silver.events (
    event_id,
    user_id,
    session_id,
    sequence_number,
    is_anonymous,
    event_type,
    uri,
    event_timestamp,
    ip_address,
    city,
    state,
    postal_code,
    browser,
    traffic_source,
    dwh_load_timestamp,
    source_system
)

-- Step 1: For each session, find the resolved user_id
-- Logic: If a session has ANY authenticated event, use that user_id
--        to backfill all anonymous events in the same session

WITH session_identity AS (
    SELECT
        session_id,
        MAX(user_id)    AS resolved_user_id
    FROM bronze.raw_events
    WHERE user_id IS NOT NULL
    GROUP BY session_id
)

-- Step 2: Join back to all events and backfill NULLs
SELECT
    e.id                                                AS event_id,
    COALESCE(e.user_id, si.resolved_user_id)            AS user_id,
    e.session_id,
    e.sequence_number,

    -- is_anonymous = TRUE if user_id was still NULL after resolution
    CASE
        WHEN COALESCE(e.user_id, si.resolved_user_id)
             IS NULL THEN TRUE
        ELSE FALSE
    END                                                 AS is_anonymous,

    e.event_type,
    e.uri,
    e.created_at                                        AS event_timestamp,
    e.ip_address,
    COALESCE(e.city, 'Unknown')                         AS city,
    e.state,
    e.postal_code,
    e.browser,
    e.traffic_source,
    CURRENT_TIMESTAMP()                                 AS dwh_load_timestamp,
    e.source_system

FROM bronze.raw_events      e
LEFT JOIN session_identity  si  ON e.session_id = si.session_id;


SELECT COUNT(*) FROM silver.events;-- Verify


-- ===========================================================================
-- TABLE 3 : ORDERS
-- SOURCE   : bronze.raw_orders
-- TRANSFORMS:
--   - Rename created_at  → order_date
--   - Rename status      → order_status
--   - Rename num_of_item → num_of_items
--   - Lifecycle NULLs preserved (NULL = event has not occurred)
-- ===========================================================================

INSERT INTO silver.orders (
    order_id,
    user_id,
    order_status,
    gender,
    num_of_items,
    order_date,
    shipped_at,
    delivered_at,
    returned_at,
    dwh_load_timestamp,
    source_system
)
SELECT
    order_id,
    user_id,
    status          AS order_status,
    gender,
    num_of_item     AS num_of_items,
    created_at      AS order_date,
    shipped_at,
    delivered_at,
    returned_at,
    CURRENT_TIMESTAMP() AS dwh_load_timestamp,
    source_system

FROM bronze.raw_orders;

SELECT COUNT(*) FROM silver.orders;-- Verify


-- ===========================================================================
-- TABLE 4 : ORDER ITEMS
-- SOURCE   : bronze.raw_order_items
-- TRANSFORMS:
--   - Rename id     → order_item_id
--   - Rename status → item_status
--   - Lifecycle NULLs preserved (NULL = event has not occurred)
-- ===========================================================================

INSERT INTO silver.order_items (
    order_item_id,
    order_id,
    user_id,
    product_id,
    inventory_item_id,
    item_status,
    sale_price,
    created_at,
    shipped_at,
    delivered_at,
    returned_at,
    dwh_load_timestamp,
    source_system
)
SELECT
    id              AS order_item_id,
    order_id,
    user_id,
    product_id,
    inventory_item_id,
    status          AS item_status,
    sale_price,
    created_at,
    shipped_at,
    delivered_at,
    returned_at,
    CURRENT_TIMESTAMP() AS dwh_load_timestamp,
    source_system

FROM bronze.raw_order_items;


SELECT COUNT(*) FROM silver.order_items;-- Verify


-- ===========================================================================
-- TABLE 5 : PRODUCTS
-- SOURCE   : bronze.raw_products + bronze.raw_distribution_centers
-- TRANSFORMS:
--   - Rename id   → product_id
--   - Rename name → product_name
--   - Replace NULL product_name → 'Unknown'
--   - Replace NULL brand        → 'Unknown'
--   - Enrich with distribution_center_name via JOIN
-- ===========================================================================

INSERT INTO silver.products (
    product_id,
    sku,
    product_name,
    brand,
    category,
    department,
    cost,
    retail_price,
    distribution_center_id,
    distribution_center_name,
    dwh_load_timestamp,
    source_system
)
SELECT
    p.id                                AS product_id,
    p.sku,
    COALESCE(p.name,  'Unknown')        AS product_name,
    COALESCE(p.brand, 'Unknown')        AS brand,
    p.category,
    p.department,
    p.cost,
    p.retail_price,
    p.distribution_center_id,
    dc.name                             AS distribution_center_name,
    CURRENT_TIMESTAMP()                 AS dwh_load_timestamp,
    p.source_system

FROM bronze.raw_products                p
LEFT JOIN bronze.raw_distribution_centers dc
       ON p.distribution_center_id = dc.id;


SELECT COUNT(*) FROM silver.products;-- Verify


-- ===========================================================================
-- TABLE 6 : INVENTORY
-- SOURCE   : bronze.raw_inventory_items
-- TRANSFORMS:
--   - Rename id                            → inventory_item_id
--   - Rename product_distribution_center_id → distribution_center_id
--   - Derive is_sold flag from sold_at
--   - Replace NULL product_name  → 'Unknown'
--   - Replace NULL product_brand → 'Unknown'
--   - Lifecycle NULL sold_at preserved (NULL = item not yet sold)
-- ===========================================================================

INSERT INTO silver.inventory (
    inventory_item_id,
    product_id,
    is_sold,
    cost,
    product_retail_price,
    product_name,
    product_brand,
    product_category,
    product_department,
    product_sku,
    distribution_center_id,
    created_at,
    sold_at,
    dwh_load_timestamp,
    source_system
)
SELECT
    id                                              AS inventory_item_id,
    product_id,

    -- Derive is_sold flag
    CASE
        WHEN sold_at IS NOT NULL THEN TRUE
        ELSE FALSE
    END                                             AS is_sold,

    cost,
    product_retail_price,
    COALESCE(product_name,  'Unknown')              AS product_name,
    COALESCE(product_brand, 'Unknown')              AS product_brand,
    product_category,
    product_department,
    product_sku,
    product_distribution_center_id                  AS distribution_center_id,
    created_at,
    sold_at,
    CURRENT_TIMESTAMP()                             AS dwh_load_timestamp,
    source_system

FROM bronze.raw_inventory_items;


SELECT COUNT(*) FROM silver.inventory;-- Verify


