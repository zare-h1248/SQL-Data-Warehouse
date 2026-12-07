# Data Catalog for Gold Layer

## Overview
The Gold Layer is the business-level data representation, structured as a star schema
for analytics and reporting. It consists of two **dimension views** and one **fact view**.

---

### 1. gold.dim_customer
- **Purpose:** Stores customer details enriched with demographic and geographic data.
- **Sources:** `silver.crm_cust_info`, `silver.erp_cust_az12`, `silver.erp_loc_a101`
- **Columns:**

| Column Name   | Data Type    | Description                                                                                   |
|---------------|--------------|-----------------------------------------------------------------------------------------------|
| customer_key  | INT          | Surrogate key that uniquely identifies each customer record in the dimension (primary key).   |
| customer_id   | INT          | Unique numerical identifier assigned to each customer in the source system.                   |
| customer_num  | NVARCHAR(50) | Alphanumeric customer code from the source system, used to join CRM and ERP data.             |
| first_name    | NVARCHAR(50) | The customer's first name.                                                                    |
| last_name     | NVARCHAR(50) | The customer's last name.                                                                     |
| gender        | NVARCHAR(50) | The customer's gender (e.g. 'Male', 'Female', 'n/a'). CRM value first, ERP value as backup.  |
| marital_status| NVARCHAR(50) | The customer's marital status (e.g. 'Married', 'Single', 'n/a').                              |
| create_date   | DATE         | The date the customer record was created in the CRM.                                          |
| birthdate     | DATE         | The customer's date of birth (YYYY-MM-DD), from the ERP.                                      |
| country       | NVARCHAR(50) | The customer's country of residence (e.g. 'Germany', 'United States'), from the ERP.         |

---

### 2. gold.dim_product
- **Purpose:** Provides information about the products and their attributes.
- **Sources:** `silver.crm_prd_info`, `silver.erp_px_cat_g1v2`
- **Note:** Only current products are included (historical versions are filtered out).
- **Columns:**

| Column Name    | Data Type    | Description                                                                 |
|----------------|--------------|-----------------------------------------------------------------------------|
| product_key    | INT          | Surrogate key that uniquely identifies each product in the dimension (primary key). |
| product_id     | INT          | Unique identifier assigned to the product for internal tracking.            |
| product_number | NVARCHAR(50) | Structured alphanumeric product code, used to link to the sales data.       |
| product_name   | NVARCHAR(50) | Descriptive name of the product (type, color, size).                        |
| category_id    | NVARCHAR(50) | Identifier of the product category, used to link to the ERP category table. |
| category       | NVARCHAR(50) | Broad classification of the product (e.g. Bikes, Components).               |
| subcategory    | NVARCHAR(50) | More detailed classification of the product within its category.            |
| maintenance    | NVARCHAR(50) | Indicates whether the product needs maintenance ('Yes', 'No').              |
| cost           | INT          | The cost or base price of the product.                                      |
| product_line   | NVARCHAR(50) | The product line or series (e.g. Road, Mountain).                           |
| start_date     | DATE         | The date the product became available for sale.                             |

---

### 3. gold.fact_sales
- **Purpose:** Stores transactional sales data for analytical purposes.
- **Sources:** `silver.crm_sales_details`, `gold.dim_product`, `gold.dim_customer`
- **Columns:**

| Column Name   | Data Type    | Description                                                              |
|---------------|--------------|--------------------------------------------------------------------------|
| order_number  | NVARCHAR(50) | Unique alphanumeric identifier of each sales order (e.g. 'SO54496').     |
| product_key   | INT          | Surrogate key linking the order to `gold.dim_product`.                   |
| customer_key  | INT          | Surrogate key linking the order to `gold.dim_customer`.                  |
| order_date    | DATE         | The date the order was placed.                                           |
| shipping_date | DATE         | The date the order was shipped to the customer.                          |
| due_date      | DATE         | The date the order payment was due.                                      |
| sales_amount  | INT          | The total monetary value of the line item (quantity * price).            |
| quantity      | INT          | The number of units ordered for the line item.                           |
| price         | INT          | The price per unit of the product for the line item.                     |
