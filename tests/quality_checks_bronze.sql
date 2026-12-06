/*
=============================================================
Quality Checks: Bronze Layer
=============================================================
Purpose:
    Finds data quality issues in the bronze tables BEFORE
    cleaning them for the silver layer:
    - NULLs or duplicates in key columns
    - Unwanted spaces in text columns
    - Inconsistent values (standardization)
    - Invalid dates and date order
    - Wrong or negative numbers (business rules)
    - Keys that do not match between tables

Usage:
    Run each check separately and look at the result.
    Comment "Expectation" says what a clean result looks like.
=============================================================
*/

USE DataWarehouse;
GO

-- ===========================================================
-- bronze.crm_cust_info
-- ===========================================================

-- NULLs or duplicates in primary key
-- Expectation: no results
SELECT cst_id, COUNT(*)
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Unwanted spaces
-- Expectation: no results
SELECT cst_key, cst_firstname, cst_lastname
FROM bronze.crm_cust_info
WHERE cst_key       != TRIM(cst_key)
   OR cst_firstname != TRIM(cst_firstname)
   OR cst_lastname  != TRIM(cst_lastname);

-- Standardization: see all possible values
SELECT DISTINCT cst_marital_status FROM bronze.crm_cust_info;
SELECT DISTINCT cst_gndr           FROM bronze.crm_cust_info;


-- ===========================================================
-- bronze.crm_prd_info
-- ===========================================================

-- NULLs or duplicates in primary key
-- Expectation: no results
SELECT prd_id, COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Unwanted spaces
-- Expectation: no results
SELECT prd_key, prd_nm
FROM bronze.crm_prd_info
WHERE prd_key != TRIM(prd_key)
   OR prd_nm  != TRIM(prd_nm);

-- Negative or missing cost
-- Expectation: no results
SELECT prd_cost
FROM bronze.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Start date after end date
-- Expectation: no results
SELECT *
FROM bronze.crm_prd_info
WHERE prd_start_dt > prd_end_dt;

-- Standardization: see all possible values
SELECT DISTINCT prd_line FROM bronze.crm_prd_info;


-- ===========================================================
-- bronze.crm_sales_details
-- ===========================================================

-- Duplicates: one order can have many products,
-- so check order + product together
-- Expectation: no results
SELECT sls_ord_num, sls_prd_key, COUNT(*)
FROM bronze.crm_sales_details
GROUP BY sls_ord_num, sls_prd_key
HAVING COUNT(*) > 1;

-- Missing keys
-- Expectation: no results
SELECT *
FROM bronze.crm_sales_details
WHERE sls_ord_num IS NULL
   OR sls_prd_key IS NULL
   OR sls_cust_id IS NULL;

-- Orphans: sales with a customer that does not exist
-- Expectation: no results
SELECT sales.*
FROM bronze.crm_sales_details AS sales
LEFT JOIN bronze.crm_cust_info AS cust
    ON sales.sls_cust_id = cust.cst_id
WHERE cust.cst_id IS NULL;

-- Invalid dates (stored as INT, format YYYYMMDD)
-- Expectation: no results
SELECT sls_order_dt
FROM bronze.crm_sales_details
WHERE sls_order_dt <= 0
   OR LEN(sls_order_dt) != 8
   OR sls_order_dt > 20500101
   OR sls_order_dt < 19000101;
-- (repeat for sls_ship_dt and sls_due_dt)

-- Wrong date order: order must be before shipping and due date
-- Expectation: no results
SELECT *
FROM bronze.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;

-- Business rule: sales = quantity * price, no NULLs, no negatives
-- Expectation: no results
SELECT sls_sales, sls_quantity, sls_price
FROM bronze.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
   OR sls_sales <= 0    OR sls_quantity <= 0    OR sls_price <= 0;


-- ===========================================================
-- bronze.erp_cust_az12
-- ===========================================================

-- NULLs or duplicates in key
-- Expectation: no results
SELECT cid, COUNT(*)
FROM bronze.erp_cust_az12
GROUP BY cid
HAVING COUNT(*) > 1 OR cid IS NULL;

-- Key match with CRM: cid should match cst_key
-- Expectation: no results
SELECT cid
FROM bronze.erp_cust_az12
WHERE cid NOT IN (SELECT cst_key FROM bronze.crm_cust_info);

-- Out-of-range birthdates
-- Expectation: no results
SELECT bdate
FROM bronze.erp_cust_az12
WHERE bdate < '1924-01-01'
   OR bdate > GETDATE();

-- Standardization: see all possible values
SELECT DISTINCT gen FROM bronze.erp_cust_az12;


-- ===========================================================
-- bronze.erp_loc_a101
-- ===========================================================

-- NULLs or duplicates in key
-- Expectation: no results
SELECT cid, COUNT(*)
FROM bronze.erp_loc_a101
GROUP BY cid
HAVING COUNT(*) > 1 OR cid IS NULL;

-- Key match with CRM: cid should match cst_key
-- Expectation: no results
SELECT cid
FROM bronze.erp_loc_a101
WHERE cid NOT IN (SELECT cst_key FROM bronze.crm_cust_info);

-- Standardization: see all possible values
SELECT DISTINCT cntry FROM bronze.erp_loc_a101;


-- ===========================================================
-- bronze.erp_px_cat_g1v2
-- ===========================================================

-- NULLs or duplicates in key
-- Expectation: no results
SELECT id, COUNT(*)
FROM bronze.erp_px_cat_g1v2
GROUP BY id
HAVING COUNT(*) > 1 OR id IS NULL;

-- Unwanted spaces
-- Expectation: no results
SELECT *
FROM bronze.erp_px_cat_g1v2
WHERE cat         != TRIM(cat)
   OR subcat      != TRIM(subcat)
   OR maintenance != TRIM(maintenance);

-- Standardization: see all possible values
SELECT DISTINCT cat         FROM bronze.erp_px_cat_g1v2;
SELECT DISTINCT subcat      FROM bronze.erp_px_cat_g1v2;
SELECT DISTINCT maintenance FROM bronze.erp_px_cat_g1v2;
