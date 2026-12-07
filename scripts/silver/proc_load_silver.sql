/*
===============================================================================
Stored Procedure : silver.load_silver
Layer            : Silver (Bronze -> Silver)
===============================================================================
Purpose:
    Loads the cleaned and standardised data from the bronze schema into the
    silver schema. It is a full reload: every silver table is emptied first
    and then filled again.

What it does:
    1. Truncates each silver table.
    2. Cleans and transforms the bronze data:
       - crm_cust_info      : removes duplicates and NULL IDs (keeps the latest
                              record per customer), trims text, decodes
                              marital status and gender
       - crm_prd_info       : splits prd_key into category ID and product key,
                              replaces missing cost with 0, decodes product
                              line, calculates the end date of each product
       - crm_sales_details  : converts integer dates to DATE (invalid -> NULL),
                              recalculates wrong or missing sales and price
       - erp_cust_az12      : removes the 'NAS' prefix, sets future birth dates
                              to NULL, standardises gender
       - erp_loc_a101       : removes '-' from the customer ID, standardises
                              country names
       - erp_px_cat_g1v2    : loaded as it is (data is already clean)
    3. Inserts the result into the silver tables.

Error handling:
    The whole load runs in a TRY/CATCH block. On failure, it prints the error
    message, number, state and line, and then re-raises the error (THROW).

Parameters:
    None. The procedure has no input and no output parameters.

Usage:
    EXEC silver.load_silver;

Note:
    Run the bronze load first. Tables are truncated one after another, so a
    failure in a later step can leave earlier tables already reloaded.
===============================================================================
*/


CREATE OR ALTER PROCEDURE silver.load_silver AS
        BEGIN
    BEGIN TRY
    
        -- ===========================================================
        -- Load silver.crm_cust_info
        -- ===========================================================
        TRUNCATE TABLE silver.crm_cust_info;
    
        WITH
        -- Fix 1: remove duplicates and NULL IDs
        deduplicated AS (
            SELECT *
            FROM (
                SELECT *,
                    ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
                FROM bronze.crm_cust_info
                WHERE cst_id IS NOT NULL
            ) t
            WHERE flag_last = 1
        ),
        -- Fix 2: remove unwanted spaces
        trimmed AS (
            SELECT
                cst_id, cst_key,
                TRIM(cst_firstname) AS cst_firstname,
                TRIM(cst_lastname)  AS cst_lastname,
                cst_marital_status, cst_gndr, cst_create_date
            FROM deduplicated
        )
        -- Fix 3: standardise values, then insert
        INSERT INTO silver.crm_cust_info (
            cst_id, cst_key, cst_firstname, cst_lastname,
            cst_marital_status, cst_gndr, cst_create_date
        )
        SELECT
            cst_id, cst_key, cst_firstname, cst_lastname,
            CASE WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
                 WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
                 ELSE 'n/a' END,
            CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
                 WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
                 ELSE 'n/a' END,
            cst_create_date
        FROM trimmed;
    
    
        -- ===========================================================
        -- Load silver.crm_prd_info
        -- ===========================================================
        TRUNCATE TABLE silver.crm_prd_info;
    
        INSERT INTO silver.crm_prd_info (
            prd_id, cat_id, prd_key, prd_nm, prd_cost,
            prd_line, prd_start_dt, prd_end_dt
        )
        SELECT
            prd_id,
            REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,     -- Fix 1: extract category ID
            SUBSTRING(prd_key, 7, LEN(prd_key))         AS prd_key,    -- Fix 1: extract product key
            prd_nm,
            ISNULL(prd_cost, 0)                         AS prd_cost,   -- Fix 2: missing cost -> 0
            CASE                                                        -- Fix 3: codes -> full names
                WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
                WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
                WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
                WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
                ELSE 'n/a'
            END                                         AS prd_line,
            CAST(prd_start_dt AS DATE)                  AS prd_start_dt,  -- Fix 5: DATETIME -> DATE
            CAST(                                                          -- Fix 4: end = day before next start
                LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt) - 1
                AS DATE
            )                                           AS prd_end_dt
        FROM bronze.crm_prd_info;
    
    
        -- ===========================================================
        -- Load silver.crm_sales_details
        -- ===========================================================
        TRUNCATE TABLE silver.crm_sales_details;
    
        INSERT INTO silver.crm_sales_details (
            sls_ord_num, sls_prd_key, sls_cust_id,
            sls_order_dt, sls_ship_dt, sls_due_dt,
            sls_sales, sls_quantity, sls_price
        )
        SELECT
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            CASE                                                    -- Fix 1: INT -> DATE, invalid -> NULL
                WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
            END AS sls_order_dt,
            CASE
                WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
            END AS sls_ship_dt,
            CASE
                WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
                ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
            END AS sls_due_dt,
            CASE                                                    -- Fix 2: sales = quantity * price
                WHEN sls_sales IS NULL
                  OR sls_sales <= 0
                  OR sls_sales != sls_quantity * ABS(sls_price)
                    THEN sls_quantity * ABS(sls_price)
                ELSE sls_sales
            END AS sls_sales,
            sls_quantity,
            CASE                                                    -- Fix 3: missing/negative price
                WHEN sls_price IS NULL OR sls_price <= 0
                    THEN sls_sales / NULLIF(sls_quantity, 0)
                ELSE sls_price
            END AS sls_price
        FROM bronze.crm_sales_details;
    
    
        -- ===========================================================
        -- Load silver.erp_cust_az12
        -- ===========================================================
        TRUNCATE TABLE silver.erp_cust_az12;
    
        INSERT INTO silver.erp_cust_az12 (
            cid, bdate, gen
        )
        SELECT
            CASE                                                          -- Fix 1: remove 'NAS' prefix
                WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
                ELSE cid
            END AS cid,
            CASE                                                          -- Fix 2: future birthdates -> NULL
                WHEN bdate > GETDATE() THEN NULL
                ELSE bdate
            END AS bdate,
            CASE                                                          -- Fix 3: standardise gender
                WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
                WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')   THEN 'Male'
                ELSE 'n/a'
            END AS gen
        FROM bronze.erp_cust_az12;
    
    
        -- ===========================================================
        -- Load silver.erp_loc_a101
        -- ===========================================================
        TRUNCATE TABLE silver.erp_loc_a101;
    
        INSERT INTO silver.erp_loc_a101 (
            cid, cntry
        )
        SELECT
            REPLACE(cid, '-', '') AS cid,                      -- Fix 1: remove '-' to match cst_key
            CASE                                               -- Fix 2: one name per country
                WHEN TRIM(cntry) = 'DE'                 THEN 'Germany'
                WHEN TRIM(cntry) IN ('US', 'USA')       THEN 'United States'
                WHEN TRIM(cntry) = '' OR cntry IS NULL  THEN 'n/a'
                ELSE TRIM(cntry)
            END AS cntry
        FROM bronze.erp_loc_a101;
    
    
        -- ===========================================================
        -- Load silver.erp_px_cat_g1v2
        -- ===========================================================
        TRUNCATE TABLE silver.erp_px_cat_g1v2;
    
        INSERT INTO silver.erp_px_cat_g1v2 (
            id, cat, subcat, maintenance
        )
        SELECT
            id, cat, subcat, maintenance                       -- no fixes needed: data is already clean
        FROM bronze.erp_px_cat_g1v2;
    
        PRINT 'Silver layer loaded successfully.';
    
    END TRY
    BEGIN CATCH
        PRINT '==========================================';
        PRINT 'ERROR OCCURRED DURING LOADING SILVER LAYER';
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number : ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error State  : ' + CAST(ERROR_STATE()  AS NVARCHAR);
        PRINT 'Error Line   : ' + CAST(ERROR_LINE()   AS NVARCHAR);
        PRINT '==========================================';
    
        THROW;  -- re-raise the error so the failure is not silent
    END CATCH;
END
