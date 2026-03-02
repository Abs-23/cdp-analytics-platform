/*
===============================================================================
Script      : 01_setup
Layer       : Environment
Author      : Abhishek Siriki
Created     : 02-28-2026
Version     : 1.0
Description : Initial environment setup for CDP Analytics Platform.
              Creates role, warehouse, database, and schemas.
-------------------------------------------------------------------------------
Dependencies: Must be run as ACCOUNTADMIN
Run Order   : Run this first before any other script
===============================================================================
*/

-- ============================================================
-- Step 1: Use the correct role
-- ============================================================
USE ROLE accountadmin;

--Create a dedicated role for this project
CREATE ROLE IF NOT EXISTS cdp_analytics_role
COMMENT = 'Primary role for this project';

GRANT ROLE cdp_analytics_role TO USER ABS23;

SHOW ROLES; -- Verify the created role


-- ============================================
--STEP 2: Create the Virtual Warehouse
-- ============================================

CREATE WAREHOUSE IF NOT EXISTS cdp_analytics_wh
    WAREHOUSE_SIZE = 'X-SMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    COMMENT = 'Primary Warehouse for CDP Analytics Project';
GRANT USAGE ON WAREHOUSE cdp_analytics_wh to ROLE cdp_analytics_role;

SHOW WAREHOUSES; --Verift the created warehouse


-- =======================================================================
--STEP 3: Create the Database
-- =======================================================================

CREATE DATABASE IF NOT EXISTS cdp_analytics_db
COMMENT = 'Primary Database for cdb_analytics_project';

GRANT OWNERSHIP ON DATABASE cdp_analytics_db TO ROLE cdp_analytics_role;
GRANT ALL PRIVILEGES ON DATABASE cdp_analytics_db TO ROLE cdp_analytics_role;

SHOW DATABASES; --Verify the created database


-- =======================================================================
-- Step 4: Create the Aedallion Architecture Schemas
-- =======================================================================

USE ROLE db_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
CREATE SCHEMA IF NOT EXISTS bronze
COMMENT = 'Raw ingestion layer';

CREATE SCHEMA IF NOT EXISTS silver
COMMENT = 'Cleansed and unified layer';

CREATE SCHEMA IF NOT EXISTS gold
COMMENT = 'Business layer';

GRANT ALL PRIVILEGES ON SCHEMA cdp_analytics_db.bronze TO ROLE cdp_analytics_role;
GRANT ALL PRIVILEGES ON SCHEMA cdp_analytics_db.silver TO ROLE cdp_analytics_role;
GRANT ALL PRIVILEGES ON SCHEMA cdp_analytics_db.gold TO ROLE cdp_analytics_role;

SHOW SCHEMAS IN DATABASE cdp_analytics_db; -- Verify the created schemas


-- =============================================================================
-- STEP 5: Create Internal Storage for raw file ingestion
-- ==============================================================================

USE ROLE cdp_analytics_role;
USE WAREHOUSE cdp_analytics_wh;
USE DATABASE cdp_analytics_db;
USE SCHEMA bronze;

CREATE STAGE IF NOT EXISTS cdp_analytics_db.bronze.raw_files
COMMENT = 'INTERNAL STAGE for raw files';

GRANT ALL PRIVILEGES ON STAGE cdp_analytics_db.bronze.raw_files TO ROLE cdp_analytics_role;

SHOW STAGES IN SCHEMA cdp_analytics_db.bronze; -- Verify the created stage.

