# SQL-Data-Warehouse
Building a modern Data Warehouse using SQL Server, including Data Modeling &amp; ETL Processes
# SQL Data Warehouse Project

A data warehouse built with SQL Server using the medallion architecture
(Bronze, Silver, Gold). It combines sales data from two source systems
(CRM and ERP) into a star schema for analytics and reporting.

Based on the "SQL Data Warehouse from Scratch" project by Data with Baraa.

## Data Flow

```mermaid
flowchart LR
    subgraph Sources
        CRM[CRM<br/>CSV files]
        ERP[ERP<br/>CSV files]
    end
    subgraph Bronze["Bronze Layer"]
        B[Raw tables<br/>as in source]
    end
    subgraph Silver["Silver Layer"]
        S[Cleaned and<br/>standardised tables]
    end
    subgraph Gold["Gold Layer"]
        G1[dim_customer]
        G2[dim_product]
        G3[fact_sales]
    end
    CRM --> B
    ERP --> B
    B -->|silver.load_silver| S
    S --> G1
    S --> G2
    S --> G3
    G1 --> G3
    G2 --> G3
    G3 --> R[Reports and analytics]
```

## Layers

| Layer  | What it contains | How it is built |
|--------|------------------|-----------------|
| Bronze | Raw data, loaded 1:1 from the CRM and ERP CSV files. No changes. | Bulk insert (truncate and load) |
| Silver | Cleaned and standardised data: duplicates removed, values trimmed and standardised, dates fixed, NULLs handled. | Stored procedure `silver.load_silver` (full reload, with error handling) |
| Gold   | Business-ready star schema: `dim_customer`, `dim_product` and `fact_sales`, joined with surrogate keys. | Views |

Source tables:

- CRM: `crm_cust_info`, `crm_prd_info`, `crm_sales_details`
- ERP: `erp_cust_az12`, `erp_loc_a101`, `erp_px_cat_g1v2`

## How to Run

**Requirements:** SQL Server Express and SQL Server Management Studio (SSMS).
Server name: `localhost\SQLEXPRESS`.

1. Download the source CSV files from the project repository and note their folder path.
2. Create the database and the schemas `bronze`, `silver` and `gold`.
3. Run the Bronze scripts: create the tables, then load the CSV files
   (update the file paths in the load script to match your computer).
4. Run the Silver scripts: create the tables, then create and run the procedure:
   ```sql
   EXEC silver.load_silver;
   ```
5. Run the Gold script to create the three views.
6. Run the quality checks and make sure every check returns no rows:
   `quality_checks_gold.sql`

## Documentation

- [Data catalog](docs/data_catalog.md): description of the gold tables and columns
- Data model: star schema with `fact_sales` linked to `dim_customer` and `dim_product`

## Repository Structure

```
├── datasets/    source CSV files (CRM and ERP)
├── docs/        data catalog and diagrams
├── scripts/     bronze, silver and gold SQL scripts
└── tests/       quality checks
```
