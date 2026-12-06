-- ===========================================================
-- silver.crm_prd_info
-- ===========================================================

-- NULLs or duplicates in primary key
-- Expectation: no results
SELECT prd_id, COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Negative or missing cost
-- Expectation: no results
SELECT prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Standardization
-- Expectation: Mountain, Road, Other Sales, Touring, n/a
SELECT DISTINCT prd_line FROM silver.crm_prd_info;

-- End date before start date
-- Expectation: no results
SELECT *
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt;
