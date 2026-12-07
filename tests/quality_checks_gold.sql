/*
===============================================================================
Quality Checks - Gold Layer
===============================================================================
Script Purpose:
    This script performs quality checks to validate the integrity, consistency,
    and accuracy of the Gold Layer. These checks ensure:
    - Uniqueness of surrogate keys and business keys in the dimension views.
    - Referential integrity between the fact view and the dimension views.
    - Validation of relationships in the data model for analytical purposes.

Usage Notes:
    - Run this script after creating the gold views.
    - Every check should return NO rows (Expectation: No results).
    - Investigate and resolve any discrepancies found during the checks.
===============================================================================
*/

-- ====================================================================
-- Checking 'gold.dim_customer'
-- ====================================================================
-- Check for uniqueness of customer_key (surrogate key)
-- Expectation: No results
SELECT
    customer_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_customer
GROUP BY customer_key
HAVING COUNT(*) > 1;

-- Check for uniqueness of customer_id (business key)
-- Duplicates here mean the joins to the ERP tables created extra rows
-- Expectation: No results
SELECT
    customer_id,
    COUNT(*) AS duplicate_count
FROM gold.dim_customer
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.dim_product'
-- ====================================================================
-- Check for uniqueness of product_key (surrogate key)
-- Expectation: No results
SELECT
    product_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_product
GROUP BY product_key
HAVING COUNT(*) > 1;

-- Check for uniqueness of product_number (business key)
-- Duplicates here mean historical product rows were not filtered out
-- Expectation: No results
SELECT
    product_number,
    COUNT(*) AS duplicate_count
FROM gold.dim_product
GROUP BY product_number
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.fact_sales'
-- ====================================================================
-- Check the data model connectivity between fact and dimensions
-- Every sale must match a customer and a product
-- Expectation: No results
SELECT *
FROM gold.fact_sales f
LEFT JOIN gold.dim_customer c
    ON c.customer_key = f.customer_key
LEFT JOIN gold.dim_product p
    ON p.product_key = f.product_key
WHERE p.product_key IS NULL
   OR c.customer_key IS NULL;

