
/*
=============================================================
Create Database and Schemas
=============================================================
Purpose:
    Creates the 'DataWarehouse' database and the schemas
    bronze, silver, gold, if they do not exist yet.
    Safe to run again: nothing is deleted.
=============================================================
*/

USE master;
GO

-- Create the database only if it does not exist
IF DB_ID('DataWarehouse') IS NULL
    CREATE DATABASE DataWarehouse;
GO

USE DataWarehouse;
GO

-- Create schemas only if they do not exist
-- (EXEC is needed because CREATE SCHEMA cannot follow an IF directly)
IF SCHEMA_ID('bronze') IS NULL EXEC('CREATE SCHEMA bronze');
IF SCHEMA_ID('silver') IS NULL EXEC('CREATE SCHEMA silver');
IF SCHEMA_ID('gold')   IS NULL EXEC('CREATE SCHEMA gold');
GO
