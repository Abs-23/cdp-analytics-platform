/*
==========================================================================
Script      : 02_bronze_ddl
Layer       : Bronze
Author      : Abhishek Siriki
Created     : 02-28-2026
Version     : 1.0
Description : Creates all raw ingestion tables in the bronze schema.
              Tables reflect source system structures exactly with 
              no transformations applied. Data is loaded as received.              
---------------------------------------------------------------------------
Dependencies :  01_setup must be run before this script
Run Order    : Execute after 01_setup
===========================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA bronze;


-- ===============================================
-- TABEL 1 : RAW USERS
-- SOURCE  : users.csv
-- ===============================================

CREATE TABLE IF NOT EXISTS bronze.raw_users (
    id                  NUMBER,
    first_name          VARCHAR(100),
    last_name           VARCHAR(100),
    email               VARCHAR(25),
    age                 NUMBER,
    gender              VARCHAR(25),
    state               VARCHAR(100),
    street_address      VARCHAR(250),
    postal_code         VARCHAR(25),
    city                VARCHAR(100),
    country             VARCHAR(100),
    latitude            FLOAT,
    longitude           FLOAT   ,
    traffic_source      VARCHAR(100),
    created_at          TIMESTAMP,
    dwh_load_timestamp  TIMESTAMP,
    source_system       VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_users; --Verify the created users table


-- ===========================================================================
-- TABLE 2 : RAW Events
-- SOURCE  : events.csv
-- ===========================================================================

CREATE TABLE IF NOT EXISTS bronze.raw_events (
    id                      NUMBER,
    user_id                 NUMBER,
    sequence_number         NUMBER,
    session_id              VARCHAR(100),
    created_at              TIMESTAMP,
    ip_address              VARCHAR(50),
    city                    VARCHAR(100),
    state                   VARCHAR(100),
    postal_code             VARCHAR(20),
    browser                 VARCHAR(50),
    traffic_source          VARCHAR(100),
    uri                     VARCHAR(500),
    event_type              VARCHAR(100),
    dwh_load_timestamp      TIMESTAMP,
    source_system           VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_events; --Verify the created events table


-- ============================================================
-- TABLE 3 : RAW ORDERS
-- SOURCE  : orders.csv
-- ============================================================

CREATE TABLE IF NOT EXISTS bronze.raw_orders (
    order_id            NUMBER,
    user_id             NUMBER,
    status              VARCHAR(50),
    gender              VARCHAR(50),
    created_at          TIMESTAMP,
    returned_at         TIMESTAMP,
    shipped_at          TIMESTAMP,
    delivered_at        TIMESTAMP,
    num_of_item         NUMBER,
    dwh_load_timestamp  TIMESTAMP,
    source_system       VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_orders; -- Verify the created orders table


-- ============================================================
-- Table 4 : RAW ORDER ITEMS
-- SOURCE  : order_items.csv
-- ============================================================

CREATE TABLE IF NOT EXISTS bronze.raw_order_items (
    id                  NUMBER,
    order_id            NUMBER,
    user_id             NUMBER,
    product_id          NUMBER,
    inventory_item_id   NUMBER,
    status              VARCHAR(50),
    created_at          TIMESTAMP,
    shipped_at          TIMESTAMP,
    delivered_at        TIMESTAMP,
    returned_at         TIMESTAMP,
    sale_price          FLOAT,
    dwh_load_timestamp  TIMESTAMP,
    source_system       VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_order_items; --Verify the created order items table


-- ============================================================
-- Table 5 : RAW PRODUCTS
-- Source  : products.csv
-- ============================================================

CREATE TABLE IF NOT EXISTS bronze.raw_products (
    id                      NUMBER,
    cost                    FLOAT,
    category                VARCHAR(100),
    name                    VARCHAR(255),
    brand                   VARCHAR(100),
    retail_price            FLOAT,
    department              VARCHAR(100),
    sku                     VARCHAR(100),
    distribution_center_id  NUMBER,
    dwh_load_timestamp      TIMESTAMP,
    source_system           VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_products; --verify the created products table


-- ============================================================
-- Table 6 : RAW INVENTORY ITEMS
-- SOURCE  : inventory_items.csv
-- ============================================================

CREATE TABLE IF NOT EXISTS bronze.raw_inventory_items (
    id                              NUMBER,
    product_id                      NUMBER,
    created_at                      TIMESTAMP,
    sold_at                         TIMESTAMP,
    cost                            FLOAT,
    product_category                VARCHAR(100),
    product_name                    VARCHAR(255),
    product_brand                   VARCHAR(100),
    product_retail_price            FLOAT,
    product_department              VARCHAR(100),
    product_sku                     VARCHAR(100),
    product_distribution_center_id  NUMBER,
    dwh_load_timestamp              TIMESTAMP,
    source_system                   VARCHAR(50)
);

DESCRIBE TABLE raw_inventory_items; --verify created inventory table


-- ============================================================
-- Table 7 : RAW DISTRIBUTION CENTERS
-- SOURCE  : distribution_centers.csv
-- ============================================================
CREATE TABLE IF NOT EXISTS bronze.raw_distribution_centers (
    id                  NUMBER,
    name                VARCHAR(255),
    latitude            FLOAT,
    longitude           FLOAT,
    dwh_load_timestamp  TIMESTAMP,
    source_system       VARCHAR(50)
);

DESCRIBE TABLE bronze.raw_distribution_centers; --verify the created distrubtion centers table

SHOW TABLES IN SCHEMA cdp_analytics_db.bronze; --verify all the tables created in the bronze layer for the data ingestion