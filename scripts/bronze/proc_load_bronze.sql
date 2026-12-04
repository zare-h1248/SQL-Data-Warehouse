/*
=============================================================
Stored Procedure: Load Bronze Layer (Source -> Bronze)
=============================================================
Purpose:
    Loads the CSV files from the CRM and ERP sources into
    the bronze tables (full load: truncate, then insert).

Usage:
    EXEC bronze.load_bronze;

Note:
    The file paths point to 'C:\DWH_Files\...'.
    Change them if your CSV files are in another folder.
=============================================================
*/

USE DataWarehouse;
GO

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME , @start_batch DATETIME, @end_batch DATETIME;

    BEGIN TRY
      SET @sta
        PRINT 'Loading Bronze Layer';

        -- ===================== CRM =====================
        TRUNCATE TABLE bronze.crm_cust_info;
        BULK INSERT bronze.crm_cust_info
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_crm\cust_info.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        TRUNCATE TABLE bronze.crm_prd_info;
        BULK INSERT bronze.crm_prd_info
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_crm\prd_info.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        TRUNCATE TABLE bronze.crm_sales_details;
        BULK INSERT bronze.crm_sales_details
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_crm\sales_details.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        -- ===================== ERP =====================
        TRUNCATE TABLE bronze.erp_cust_az12;
        BULK INSERT bronze.erp_cust_az12
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_erp\CUST_AZ12.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        TRUNCATE TABLE bronze.erp_loc_a101;
        BULK INSERT bronze.erp_loc_a101
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_erp\LOC_A101.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        TRUNCATE TABLE bronze.erp_px_cat_g1v2;
        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'C:\DWH_Files\sql-data-warehouse-project-main\01_datasets\source_erp\PX_CAT_G1V2.csv'
        WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', TABLOCK);

        PRINT 'Bronze Layer loaded in '
            + CAST(DATEDIFF(SECOND, @start_time, GETDATE()) AS NVARCHAR)
            + ' seconds';
    END TRY
    BEGIN CATCH
        PRINT 'ERROR while loading Bronze Layer: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

--EXEC bronze.load_bronze
