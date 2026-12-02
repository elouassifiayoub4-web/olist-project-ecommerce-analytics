USE OlistDB;
GO

TRUNCATE TABLE raw.customers;
BULK INSERT raw.customers FROM 'C:\olist-project\data\olist_customers_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.geolocation;
BULK INSERT raw.geolocation FROM 'C:\olist-project\data\olist_geolocation_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.order_items;
BULK INSERT raw.order_items FROM 'C:\olist-project\data\olist_order_items_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.order_payments;
BULK INSERT raw.order_payments FROM 'C:\olist-project\data\olist_order_payments_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.orders;
BULK INSERT raw.orders FROM 'C:\olist-project\data\olist_orders_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.products;
BULK INSERT raw.products FROM 'C:\olist-project\data\olist_products_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.sellers;
BULK INSERT raw.sellers FROM 'C:\olist-project\data\olist_sellers_dataset.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

TRUNCATE TABLE raw.category_translation;
BULK INSERT raw.category_translation FROM 'C:\olist-project\data\product_category_name_translation.csv'
WITH (FORMAT='CSV', FIRSTROW=2, FIELDQUOTE='"', CODEPAGE='65001', ROWTERMINATOR='0x0a');
GO

-- Contrôle
SELECT 'customers' AS table_name, COUNT(*) AS nb_lignes FROM raw.customers
UNION ALL SELECT 'geolocation',          COUNT(*) FROM raw.geolocation
UNION ALL SELECT 'order_items',          COUNT(*) FROM raw.order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM raw.order_payments
UNION ALL SELECT 'orders',               COUNT(*) FROM raw.orders
UNION ALL SELECT 'products',             COUNT(*) FROM raw.products
UNION ALL SELECT 'sellers',              COUNT(*) FROM raw.sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM raw.category_translation;