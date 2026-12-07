
/*
===============================================================================
Script:      gold_dim_customer.sql
Layer:       Gold
Object:      View gold.dim_customer
===============================================================================
Purpose:
    Creates the customer dimension for the star schema.
    It combines customer data from the CRM and ERP sources into one view.

Sources (silver layer):
    - silver.crm_cust_info   (main customer data)
    - silver.erp_cust_az12   (birthdate, gender backup)
    - silver.erp_loc_a101    (country)

Logic:
    - customer_key: surrogate key created with ROW_NUMBER()
    - Joins: crm_cust_info.cst_key = erp_cust_az12.cid
             crm_cust_info.cst_key = erp_loc_a101.cid
      (LEFT JOIN, so no CRM customer is lost)
    - Gender: CRM is the master source. If CRM gender is 'n/a',
      the ERP gender is used instead.

Usage:
    SELECT * FROM gold.dim_customer;
===============================================================================
*/

CREATE OR ALTER VIEW gold.dim_customer AS
SELECT
    ROW_NUMBER() OVER (ORDER BY cus.cst_id) AS customer_key,
    cus.cst_id                              AS customer_id,
    cus.cst_key                             AS customer_num,
    cus.cst_firstname                       AS first_name,
    cus.cst_lastname                        AS last_name,
    CASE
        WHEN cus.cst_gndr != 'n/a' THEN cus.cst_gndr
        ELSE COALESCE(ca.gen, 'n/a')
    END                                     AS gender,
    cus.cst_marital_status                  AS marital_status,
    cus.cst_create_date                     AS create_date,
    ca.bdate                                AS birthdate,
    la.cntry                                AS country
FROM silver.crm_cust_info cus
LEFT JOIN silver.erp_cust_az12 ca
    ON cus.cst_key = ca.cid
LEFT JOIN silver.erp_loc_a101 la
    ON cus.cst_key = la.cid;
GO
