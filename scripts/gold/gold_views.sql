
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


/*
===============================================================================
Script:      gold_dim_product.sql
Layer:       Gold
Object:      View gold.dim_product
===============================================================================
Purpose:
    Creates the product dimension for the star schema.
    It combines product data from the CRM with category data from the ERP.

Sources (silver layer):
    - silver.crm_prd_info     (main product data)
    - silver.erp_px_cat_g1v2  (category, subcategory, maintenance)

Logic:
    - product_key: surrogate key created with ROW_NUMBER()
    - Join: crm_prd_info.cat_id = erp_px_cat_g1v2.id
      (LEFT JOIN, so no product is lost)
    - Only current products are kept (prd_end_dt IS NULL).
      Historical versions of a product are filtered out.

Usage:
    SELECT * FROM gold.dim_product;
===============================================================================
*/

CREATE OR ALTER VIEW gold.dim_product AS
SELECT
    ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) AS product_key,
    pn.prd_id        AS product_id,
    pn.prd_key       AS product_number,
    pn.prd_nm        AS product_name,
    pn.cat_id        AS category_id,
    pc.cat           AS category,
    pc.subcat        AS subcategory,
    pc.maintenance   AS maintenance,
    pn.prd_cost      AS cost,
    pn.prd_line      AS product_line,
    pn.prd_start_dt  AS start_date
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id
WHERE pn.prd_end_dt IS NULL;
GO
/*
===============================================================================
Script:      gold_fact_sales.sql
Layer:       Gold
Object:      View gold.fact_sales
===============================================================================
Purpose:
    Creates the sales fact table for the star schema.
    It holds the sales transactions and links them to the dimensions
    with surrogate keys.

Sources:
    - silver.crm_sales_details  (sales transactions)
    - gold.dim_product          (product_key)
    - gold.dim_customer         (customer_key)

Logic:
    - sls_prd_key  = dim_product.product_number
    - sls_cust_id  = dim_customer.customer_id
      (LEFT JOIN, so no sales row is lost)
    - The business keys are replaced by the surrogate keys
      product_key and customer_key.

Note:
    Create the two dimension views first.

Usage:
    SELECT * FROM gold.fact_sales;
===============================================================================
*/

CREATE OR ALTER VIEW gold.fact_sales AS
SELECT
    sd.sls_ord_num   AS order_number,
    pr.product_key   AS product_key,
    cu.customer_key  AS customer_key,
    sd.sls_order_dt  AS order_date,
    sd.sls_ship_dt   AS shipping_date,
    sd.sls_due_dt    AS due_date,
    sd.sls_sales     AS sales_amount,
    sd.sls_quantity  AS quantity,
    sd.sls_price     AS price
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_product pr
    ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customer cu
    ON sd.sls_cust_id = cu.customer_id;
GO
