/*
===============================================================================
Script      : 03_bronze_ingestion
Layer       : Bronze
Author      : Abhishek Siriki
Created     : 03-01-2026
Version     : 1.0
Description : Loads raw CSV files from internal stage into bronze tables
              using COPY INTO command.
-------------------------------------------------------------------------------
Dependencies: 01_setup and 02_bronze_ddl must be executed first
Run Order   : Execute after 02_bronze_ddl
===============================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA bronze;

-- ============================================================
-- Step 1: Create File Format
-- ============================================================

CREATE OR REPLACE FILE FORMAT cdp_analytics_db.bronze.csv_file_format
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\n'
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('NULL', 'null', 'N/A', '')
    EMPTY_FIELD_AS_NULL = TRUE
    COMPRESSION = AUTO;

    SHOW FILE FORMATS IN SCHEMA cdp_analytics_db.bronze; --verify the created file format

-- ===============================================================
-- Step 2: Load raw users
-- ===============================================================

COPY INTO cdp_analytics_db.bronze.raw_users (
    id, first_name, last_name, email, age, gender,
    state, street_address, postal_code, city, country,
    latitude, longitude, traffic_source, created_at,
    dwh_load_timestamp, source_system
)
FROM (
    SELECT $1, $2, $3, $4, $5, $6,
        $7, $8, $9, $10, $11,
        $12, $13, $14, $15,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/users.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_users; --verify the records


-- ============================================================
-- Step 3: Load Raw Orders
-- ============================================================
COPY INTO cdp_analytics_db.bronze.raw_orders (
    order_id, user_id, status, gender,
    created_at, returned_at, shipped_at, delivered_at,
    num_of_item, dwh_load_timestamp, source_system
)
FROM (
    SELECT
        $1, $2, $3, $4,
        $5, $6, $7, $8,
        $9,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/orders.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_orders; --verify the records


-- ================================================================
-- STEP 4: Load Raw Order Items
-- ================================================================

COPY INTO cdp_analytics_db.bronze.raw_order_items (
    id, order_id, user_id, product_id,
    inventory_item_id, status, created_at,
    shipped_at, delivered_at, returned_at,
    sale_price, dwh_load_timestamp, source_system
)
FROM (
    SELECT
      $1, $2, $3, $4,
        $5, $6, $7,
        $8, $9, $10,
        $11,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/order_items.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_order_items; --verify the records


-- ============================================================
-- Step 5: Load Raw Products
-- ============================================================

COPY INTO cdp_analytics_db.bronze.raw_products (
    id, cost, category, name, brand,
    retail_price, department, sku,
    distribution_center_id,
    dwh_load_timestamp, source_system
)
FROM (
    SELECT
        $1, $2, $3, $4, $5,
        $6, $7, $8,
        $9,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/products.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_products; --verify the records


-- ============================================================
-- Step 6: Load Raw Inventory Items
-- ============================================================

COPY INTO cdp_analytics_db.bronze.raw_inventory_items (
    id, product_id, created_at, sold_at,
    cost, product_category, product_name,
    product_brand, product_retail_price,
    product_department, product_sku,
    product_distribution_center_id,
    dwh_load_timestamp, source_system
)
FROM (
    SELECT
        $1, $2, $3, $4,
        $5, $6, $7,
        $8, $9,
        $10, $11,
        $12,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/inventory_items.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_inventory_items; --verify the records


-- ============================================================
-- Step 7: Load Raw Distribution Centers
-- ============================================================

COPY INTO cdp_analytics_db.bronze.raw_distribution_centers (
    id, name, latitude, longitude,
    dwh_load_timestamp, source_system
)
FROM (
    SELECT
        $1, $2, $3, $4,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/distribution_centers.csv
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_distribution_centers;


-- ============================================================
-- Step 8: Load Raw Events
-- ============================================================

COPY INTO cdp_analytics_db.bronze.raw_events (
    id, user_id, sequence_number, session_id,
    created_at, ip_address, city, state,
    postal_code, browser, traffic_source,
    uri, event_type,
    dwh_load_timestamp, source_system
)
FROM (
    SELECT
        $1, $2, $3, $4,
        $5, $6, $7, $8,
        $9, $10, $11,
        $12, $13,
        CURRENT_TIMESTAMP(),
        'THELOOK_ECOMMERCE'
    FROM @cdp_analytics_db.bronze.raw_files/events.csv.gz
)
FILE_FORMAT = (FORMAT_NAME = 'cdp_analytics_db.bronze.csv_file_format')
ON_ERROR = 'CONTINUE';

SELECT COUNT(*) FROM cdp_analytics_db.bronze.raw_events;--verify the records


-- ============================================================
-- Step 9: Running Null Checks on all tables
-- ============================================================

SELECT
    COUNT(*) AS total_rows,
    COUNT_IF(id IS NULL)             AS null_id,
    COUNT_IF(first_name IS NULL)     AS null_first_name,
    COUNT_IF(last_name IS NULL)      AS null_last_name,
    COUNT_IF(email IS NULL)          AS null_email,
    COUNT_IF(age IS NULL)            AS null_age,
    COUNT_IF(gender IS NULL)         AS null_gender,
    COUNT_IF(country IS NULL)        AS null_country,
    COUNT_IF(city IS NULL)           AS null_city,
    COUNT_IF(created_at IS NULL)     AS null_created_at
FROM bronze.raw_users;


SELECT
    COUNT(*)                            AS total_rows,
    COUNT_IF(ORDER_ID IS NULL)          AS null_order_id,
    COUNT_IF(USER_ID IS NULL)           AS null_user_id,
    COUNT_IF(STATUS IS NULL)            AS null_status,
    COUNT_IF(GENDER IS NULL)            AS null_gender,
    COUNT_IF(CREATED_AT IS NULL)        AS null_created_at,
    COUNT_IF(RETURNED_AT IS NULL)       AS null_returned_at,
    COUNT_IF(SHIPPED_AT IS NULL)        AS null_shipped_at,
    COUNT_IF(DELIVERED_AT IS NULL)      AS null_delivered_at,
    COUNT_IF(NUM_OF_ITEM IS NULL)       AS null_num_of_item
FROM bronze.raw_orders;


SELECT
    COUNT(*)                                AS total_rows,
    COUNT_IF(ID IS NULL)                    AS null_id,
    COUNT_IF(ORDER_ID IS NULL)              AS null_order_id,
    COUNT_IF(USER_ID IS NULL)               AS null_user_id,
    COUNT_IF(PRODUCT_ID IS NULL)            AS null_product_id,
    COUNT_IF(INVENTORY_ITEM_ID IS NULL)     AS null_inventory_item_id,
    COUNT_IF(STATUS IS NULL)                AS null_status,
    COUNT_IF(CREATED_AT IS NULL)            AS null_created_at,
    COUNT_IF(SHIPPED_AT IS NULL)            AS null_shipped_at,
    COUNT_IF(DELIVERED_AT IS NULL)          AS null_delivered_at,
    COUNT_IF(RETURNED_AT IS NULL)           AS null_returned_at,
    COUNT_IF(SALE_PRICE IS NULL)            AS null_sale_price
FROM bronze.raw_order_items;


SELECT
    COUNT(*)                                    AS total_rows,
    COUNT_IF(ID IS NULL)                        AS null_id,
    COUNT_IF(COST IS NULL)                      AS null_cost,
    COUNT_IF(CATEGORY IS NULL)                  AS null_category,
    COUNT_IF(NAME IS NULL)                      AS null_name,
    COUNT_IF(BRAND IS NULL)                     AS null_brand,
    COUNT_IF(RETAIL_PRICE IS NULL)              AS null_retail_price,
    COUNT_IF(DEPARTMENT IS NULL)                AS null_department,
    COUNT_IF(SKU IS NULL)                       AS null_sku,
    COUNT_IF(DISTRIBUTION_CENTER_ID IS NULL)    AS null_distribution_center_id
FROM bronze.raw_products;


SELECT
    COUNT(*)                                        AS total_rows,
    COUNT_IF(ID IS NULL)                            AS null_id,
    COUNT_IF(PRODUCT_ID IS NULL)                    AS null_product_id,
    COUNT_IF(CREATED_AT IS NULL)                    AS null_created_at,
    COUNT_IF(SOLD_AT IS NULL)                       AS null_sold_at,
    COUNT_IF(COST IS NULL)                          AS null_cost,
    COUNT_IF(PRODUCT_CATEGORY IS NULL)              AS null_product_category,
    COUNT_IF(PRODUCT_NAME IS NULL)                  AS null_product_name,
    COUNT_IF(PRODUCT_BRAND IS NULL)                 AS null_product_brand,
    COUNT_IF(PRODUCT_RETAIL_PRICE IS NULL)          AS null_product_retail_price,
    COUNT_IF(PRODUCT_DEPARTMENT IS NULL)            AS null_product_department,
    COUNT_IF(PRODUCT_SKU IS NULL)                   AS null_product_sku,
    COUNT_IF(PRODUCT_DISTRIBUTION_CENTER_ID IS NULL) AS null_distribution_center_id
FROM bronze.raw_inventory_items;

    
SELECT
    COUNT(*)                                AS total_rows,
    COUNT_IF(ID IS NULL)                    AS null_id,
    COUNT_IF(USER_ID IS NULL)               AS null_user_id,
    COUNT_IF(SEQUENCE_NUMBER IS NULL)       AS null_sequence_number,
    COUNT_IF(SESSION_ID IS NULL)            AS null_session_id,
    COUNT_IF(CREATED_AT IS NULL)            AS null_created_at,
    COUNT_IF(IP_ADDRESS IS NULL)            AS null_ip_address,
    COUNT_IF(CITY IS NULL)                  AS null_city,
    COUNT_IF(STATE IS NULL)                 AS null_state,
    COUNT_IF(POSTAL_CODE IS NULL)           AS null_postal_code,
    COUNT_IF(BROWSER IS NULL)               AS null_browser,
    COUNT_IF(TRAFFIC_SOURCE IS NULL)        AS null_traffic_source,
    COUNT_IF(URI IS NULL)                   AS null_uri,
    COUNT_IF(EVENT_TYPE IS NULL)            AS null_event_type
FROM bronze.raw_events;


SELECT
    COUNT(*)                        AS total_rows,
    COUNT_IF(NAME IS NULL)          AS null_name,
    COUNT_IF(LATITUDE IS NULL)      AS null_latitude,
    COUNT_IF(LONGITUDE IS NULL)     AS null_longitude
FROM bronze.raw_distribution_centers;
