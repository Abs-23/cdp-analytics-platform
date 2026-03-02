/*
===========================================================================
Script      : 04_ddl_silver
Layer       : Silver
Author      : Abhishek Siriki
Created     : 03-02-2026
Version     : 1.0
Description : Creates all Silver layer tables. Silver is the cleaned,
              standardized, and unified layer. Columns are renamed to
              consistent conventions, data types are corrected, NULLs
              are handled, and identity resolution is prepared.
---------------------------------------------------------------------------
Dependencies: 01_setup, 02_bronze_ddl, 03_bronze_ingestion
Run Order   : Execute after 03_bronze_ingestion
===========================================================================
*/

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA silver;


-- ===========================================================================
-- TABLE 1 : CUSTOMERS
-- SOURCE   : bronze.raw_users
-- PURPOSE  : Cleaned customer profiles with standardized columns,
--            NULL handling, and derived age group segmentation
-- ===========================================================================

CREATE TABLE IF NOT EXISTS cdp_analytics_db.silver.customers (
    customer_id             NUMBER          NOT NULL COMMENT 'Primary key — unique customer identifier',
    first_name              VARCHAR(100)             COMMENT 'Customer first name',
    last_name               VARCHAR(100)             COMMENT 'Customer last name',
    full_name               VARCHAR(200)             COMMENT 'Derived: first_name + last_name concatenated',
    email                   VARCHAR(255)             COMMENT 'Customer email address',
    age                     NUMBER                   COMMENT 'Customer age in years',
    age_group               VARCHAR(50)              COMMENT 'Derived: age bucket — Teen / Adult / Senior',
    gender                  VARCHAR(25)              COMMENT 'Customer gender — NULL replaced with Unknown',
    street_address          VARCHAR(250)             COMMENT 'Customer street address',
    city                    VARCHAR(100)             COMMENT 'Customer city — NULL replaced with Unknown',
    state                   VARCHAR(100)             COMMENT 'Customer state',
    postal_code             VARCHAR(25)              COMMENT 'Customer postal code',
    country                 VARCHAR(100)             COMMENT 'Customer country',
    latitude                FLOAT                    COMMENT 'Geolocation latitude',
    longitude               FLOAT                    COMMENT 'Geolocation longitude',
    traffic_source          VARCHAR(100)             COMMENT 'Channel through which customer was acquired',
    created_at              TIMESTAMP_NTZ(9)         COMMENT 'Account creation timestamp',
    dwh_load_timestamp      TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system           VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.customers IS 'Cleaned and standardized customer profiles. Source: bronze.raw_users.';


-- ===========================================================================
-- TABLE 2 : EVENTS
-- SOURCE   : bronze.raw_events
-- PURPOSE  : Cleaned behavioral events with identity resolution applied.
--            Anonymous user_ids are backfilled using session_id matching.
--            This is the core CDP identity resolution table.
-- ===========================================================================

CREATE TABLE IF NOT EXISTS silver.events (
    event_id                NUMBER          NOT NULL COMMENT 'Primary key — unique event identifier',
    user_id                 NUMBER                   COMMENT 'Customer identifier — NULL backfilled via identity resolution on session_id',
    session_id              VARCHAR(100)             COMMENT 'Session identifier — key used for identity resolution',
    sequence_number         NUMBER                   COMMENT 'Event sequence within a session',
    is_anonymous            BOOLEAN                  COMMENT 'Derived: TRUE if user_id was NULL after identity resolution',
    event_type              VARCHAR(100)             COMMENT 'Type of behavioral event — e.g. page view, purchase',
    uri                     VARCHAR(500)             COMMENT 'Page URI where event occurred',
    event_timestamp         TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when event occurred — renamed from created_at',
    ip_address              VARCHAR(50)              COMMENT 'IP address at time of event',
    city                    VARCHAR(100)             COMMENT 'City derived from IP — NULL replaced with Unknown',
    state                   VARCHAR(100)             COMMENT 'State derived from IP',
    postal_code             VARCHAR(20)              COMMENT 'Postal code derived from IP',
    browser                 VARCHAR(50)              COMMENT 'Browser used during event',
    traffic_source          VARCHAR(100)             COMMENT 'Traffic source for the session',
    dwh_load_timestamp      TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system           VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.events IS 'Cleaned behavioral events with identity resolution. Anonymous user_ids backfilled via session_id. Source: bronze.raw_events.';


-- ===========================================================================
-- TABLE 3 : ORDERS
-- SOURCE   : bronze.raw_orders
-- PURPOSE  : Cleaned order headers with standardized column names
--            and lifecycle NULL handling
-- ===========================================================================

CREATE TABLE IF NOT EXISTS silver.orders (
    order_id                NUMBER          NOT NULL COMMENT 'Primary key — unique order identifier',
    user_id                 NUMBER                   COMMENT 'Foreign key — references silver.customers.customer_id',
    order_status            VARCHAR(50)              COMMENT 'Current order status — renamed from status',
    gender                  VARCHAR(50)              COMMENT 'Gender associated with order',
    num_of_items            NUMBER                   COMMENT 'Number of items in the order — renamed from num_of_item',
    order_date              TIMESTAMP_NTZ(9)         COMMENT 'Order creation date — renamed from created_at',
    shipped_at              TIMESTAMP_NTZ(9)         COMMENT 'Shipment timestamp — NULL means not yet shipped',
    delivered_at            TIMESTAMP_NTZ(9)         COMMENT 'Delivery timestamp — NULL means not yet delivered',
    returned_at             TIMESTAMP_NTZ(9)         COMMENT 'Return timestamp — NULL means order was not returned',
    dwh_load_timestamp      TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system           VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.orders IS 'Cleaned order headers with standardized naming. Lifecycle NULLs preserved — NULL date means event has not occurred. Source: bronze.raw_orders.';


-- ===========================================================================
-- TABLE 4 : ORDER ITEMS
-- SOURCE   : bronze.raw_order_items
-- PURPOSE  : Cleaned line items per order with sale price retained.
--            Lifecycle NULLs preserved consistent with silver.orders.
-- ===========================================================================

CREATE TABLE IF NOT EXISTS silver.order_items (
    order_item_id           NUMBER          NOT NULL COMMENT 'Primary key — unique order item identifier — renamed from id',
    order_id                NUMBER                   COMMENT 'Foreign key — references silver.orders.order_id',
    user_id                 NUMBER                   COMMENT 'Foreign key — references silver.customers.customer_id',
    product_id              NUMBER                   COMMENT 'Foreign key — references silver.products.product_id',
    inventory_item_id       NUMBER                   COMMENT 'Foreign key — references silver.inventory.inventory_item_id',
    item_status             VARCHAR(50)              COMMENT 'Line item status — renamed from status',
    sale_price              FLOAT                    COMMENT 'Actual price at which item was sold',
    created_at              TIMESTAMP_NTZ(9)         COMMENT 'Order item creation timestamp',
    shipped_at              TIMESTAMP_NTZ(9)         COMMENT 'Shipment timestamp — NULL means not yet shipped',
    delivered_at            TIMESTAMP_NTZ(9)         COMMENT 'Delivery timestamp — NULL means not yet delivered',
    returned_at             TIMESTAMP_NTZ(9)         COMMENT 'Return timestamp — NULL means item was not returned',
    dwh_load_timestamp      TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system           VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.order_items IS 'Cleaned order line items. Lifecycle NULLs preserved. Source: bronze.raw_order_items.';


-- ===========================================================================
-- TABLE 5 : PRODUCTS
-- SOURCE   : bronze.raw_products + bronze.raw_distribution_centers
-- PURPOSE  : Cleaned product catalog enriched with distribution center
--            name. NULL brand and name replaced with Unknown.
-- ===========================================================================

CREATE TABLE IF NOT EXISTS silver.products (
    product_id                  NUMBER          NOT NULL COMMENT 'Primary key — unique product identifier — renamed from id',
    sku                         VARCHAR(100)             COMMENT 'Stock keeping unit — unique product code',
    product_name                VARCHAR(255)             COMMENT 'Product name — NULL replaced with Unknown — renamed from name',
    brand                       VARCHAR(100)             COMMENT 'Product brand — NULL replaced with Unknown',
    category                    VARCHAR(100)             COMMENT 'Product category',
    department                  VARCHAR(100)             COMMENT 'Product department',
    cost                        FLOAT                    COMMENT 'Product cost price',
    retail_price                FLOAT                    COMMENT 'Product retail price',
    distribution_center_id      NUMBER                   COMMENT 'Foreign key — references raw_distribution_centers.id',
    distribution_center_name    VARCHAR(255)             COMMENT 'Enriched: distribution center name joined from bronze.raw_distribution_centers',
    dwh_load_timestamp          TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system               VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.products IS 'Cleaned product catalog enriched with distribution center name. NULL brand and name replaced with Unknown. Source: bronze.raw_products + bronze.raw_distribution_centers.';


-- ===========================================================================
-- TABLE 6 : INVENTORY
-- SOURCE   : bronze.raw_inventory_items
-- PURPOSE  : Cleaned inventory with sold vs unsold flag derived from
--            sold_at. NULL product_name and product_brand replaced
--            with Unknown.
-- ===========================================================================

CREATE TABLE IF NOT EXISTS silver.inventory (
    inventory_item_id               NUMBER          NOT NULL COMMENT 'Primary key — unique inventory item identifier — renamed from id',
    product_id                      NUMBER                   COMMENT 'Foreign key — references silver.products.product_id',
    is_sold                         BOOLEAN                  COMMENT 'Derived: TRUE if sold_at is NOT NULL — FALSE if item is unsold',
    cost                            FLOAT                    COMMENT 'Cost of this inventory unit',
    product_retail_price            FLOAT                    COMMENT 'Retail price of this inventory unit',
    product_name                    VARCHAR(255)             COMMENT 'Product name — NULL replaced with Unknown',
    product_brand                   VARCHAR(100)             COMMENT 'Product brand — NULL replaced with Unknown',
    product_category                VARCHAR(100)             COMMENT 'Product category',
    product_department              VARCHAR(100)             COMMENT 'Product department',
    product_sku                     VARCHAR(100)             COMMENT 'Product SKU',
    distribution_center_id          NUMBER                   COMMENT 'Distribution center identifier — renamed from product_distribution_center_id',
    created_at                      TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when inventory item was created',
    sold_at                         TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when item was sold — NULL means unsold',
    dwh_load_timestamp              TIMESTAMP_NTZ(9)         COMMENT 'Timestamp when record was loaded into Silver',
    source_system                   VARCHAR(50)              COMMENT 'Source system — THELOOK_ECOMMERCE'

);

COMMENT ON TABLE silver.inventory IS 'Cleaned inventory items with is_sold flag derived from sold_at. Source: bronze.raw_inventory_items.';


-- ===========================================================================
-- Verify all Silver tables were created successfully
-- ===========================================================================

SHOW TABLES IN SCHEMA cdp_analytics_db.silver;