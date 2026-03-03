# Data Sources

## TheLook eCommerce

- **Source:** Kaggle
- **URL:** https://www.kaggle.com/datasets/mustafakeser4/looker-ecommerce-bigquery-dataset
- **Files required:** users.csv, events.csv.gz, orders.csv, order_items.csv, 
  products.csv, inventory_items.csv, distribution_centers.csv

## Setup Instructions

1. Download all 7 files from the Kaggle link above
2. Upload to your Snowflake internal stage using:
   PUT file://path/to/file @cdp_analytics_db.bronze.raw_files
3. Run scripts in order — starting with 01_setup.sql