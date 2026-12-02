-- 05_mart.sql
-- Couche Gold : modèle en étoile pour Power BI
USE OlistDB;
GO

---------------------------------------------------------------
-- DIM_CUSTOMER : 1 ligne par vrai client (customer_unique_id)
-- On garde l'adresse de sa commande la plus récente
---------------------------------------------------------------
DROP TABLE IF EXISTS mart.dim_customer;
WITH c AS (
    SELECT
        c.customer_unique_id,
        c.customer_zip_code_prefix,
        c.customer_city,
        c.customer_state,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                           ORDER BY o.order_purchase_timestamp DESC) AS rn
    FROM staging.customers c
    JOIN staging.orders o ON o.customer_id = c.customer_id
)
SELECT customer_unique_id, customer_zip_code_prefix, customer_city, customer_state
INTO mart.dim_customer
FROM c
WHERE rn = 1;
GO

---------------------------------------------------------------
-- DIM_PRODUCT
---------------------------------------------------------------
DROP TABLE IF EXISTS mart.dim_product;
SELECT product_id, product_category, product_photos_qty,
       product_weight_g, product_length_cm, product_height_cm, product_width_cm
INTO mart.dim_product
FROM staging.products;
GO

---------------------------------------------------------------
-- DIM_SELLER
---------------------------------------------------------------
DROP TABLE IF EXISTS mart.dim_seller;
SELECT seller_id, seller_zip_code_prefix, seller_city, seller_state
INTO mart.dim_seller
FROM staging.sellers;
GO

---------------------------------------------------------------
-- DIM_DATE : un calendrier de 2016 à 2018
---------------------------------------------------------------
DROP TABLE IF EXISTS mart.dim_date;
WITH d AS (
    SELECT CAST('2016-01-01' AS date) AS date_key
    UNION ALL
    SELECT DATEADD(day, 1, date_key) FROM d WHERE date_key < '2018-12-31'
)
SELECT
    date_key,
    YEAR(date_key)              AS [year],
    DATEPART(quarter, date_key) AS [quarter],
    MONTH(date_key)             AS month_num,
    DATENAME(month, date_key)   AS month_name,
    FORMAT(date_key, 'yyyy-MM') AS year_month,
    DATENAME(weekday, date_key) AS day_name
INTO mart.dim_date
FROM d
OPTION (MAXRECURSION 0);
GO

---------------------------------------------------------------
-- FACT_ORDER_ITEMS : 1 ligne par article commandé
---------------------------------------------------------------
DROP TABLE IF EXISTS mart.fact_order_items;
WITH rev AS (
    SELECT order_id, AVG(CAST(review_score AS decimal(4,2))) AS review_score
    FROM staging.order_reviews
    GROUP BY order_id
)
SELECT
    oi.order_id,
    oi.order_item_id,
    c.customer_unique_id,
    oi.product_id,
    oi.seller_id,
    CAST(o.order_purchase_timestamp AS date)      AS order_date,
    o.order_status,
    oi.price,
    oi.freight_value,
    oi.price + oi.freight_value                   AS total_amount,
    CAST(o.order_delivered_customer_date AS date) AS delivered_date,
    CAST(o.order_estimated_delivery_date AS date) AS estimated_delivery_date,
    DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
    CASE
        WHEN o.order_delivered_customer_date IS NULL THEN NULL
        WHEN CAST(o.order_delivered_customer_date AS date)
             > CAST(o.order_estimated_delivery_date AS date) THEN 1
        ELSE 0
    END                                           AS is_late,
    r.review_score
INTO mart.fact_order_items
FROM staging.order_items oi
JOIN staging.orders    o ON o.order_id    = oi.order_id
JOIN staging.customers c ON c.customer_id = o.customer_id
LEFT JOIN rev          r ON r.order_id    = oi.order_id;
GO

---------------------------------------------------------------
-- CLÉS PRIMAIRES
---------------------------------------------------------------
ALTER TABLE mart.dim_customer ALTER COLUMN customer_unique_id NVARCHAR(50) NOT NULL;
ALTER TABLE mart.dim_product  ALTER COLUMN product_id NVARCHAR(50) NOT NULL;
ALTER TABLE mart.dim_seller   ALTER COLUMN seller_id NVARCHAR(50) NOT NULL;
ALTER TABLE mart.dim_date     ALTER COLUMN date_key DATE NOT NULL;
ALTER TABLE mart.fact_order_items ALTER COLUMN order_id NVARCHAR(50) NOT NULL;
ALTER TABLE mart.fact_order_items ALTER COLUMN order_item_id INT NOT NULL;
GO

ALTER TABLE mart.dim_customer ADD CONSTRAINT PK_dim_customer PRIMARY KEY (customer_unique_id);
ALTER TABLE mart.dim_product  ADD CONSTRAINT PK_dim_product  PRIMARY KEY (product_id);
ALTER TABLE mart.dim_seller   ADD CONSTRAINT PK_dim_seller   PRIMARY KEY (seller_id);
ALTER TABLE mart.dim_date     ADD CONSTRAINT PK_dim_date     PRIMARY KEY (date_key);
ALTER TABLE mart.fact_order_items ADD CONSTRAINT PK_fact_order_items PRIMARY KEY (order_id, order_item_id);
GO

---------------------------------------------------------------
-- CONTRÔLE QUALITÉ
---------------------------------------------------------------
SELECT 'dim_customer' AS table_name, COUNT(*) AS nb_lignes FROM mart.dim_customer
UNION ALL SELECT 'dim_product',      COUNT(*) FROM mart.dim_product
UNION ALL SELECT 'dim_seller',       COUNT(*) FROM mart.dim_seller
UNION ALL SELECT 'dim_date',         COUNT(*) FROM mart.dim_date
UNION ALL SELECT 'fact_order_items', COUNT(*) FROM mart.fact_order_items;

-- Lignes de faits sans produit ou sans client correspondant (doit renvoyer 0)
SELECT COUNT(*) AS faits_orphelins
FROM mart.fact_order_items f
LEFT JOIN mart.dim_product  p ON p.product_id = f.product_id
LEFT JOIN mart.dim_customer c ON c.customer_unique_id = f.customer_unique_id
WHERE p.product_id IS NULL OR c.customer_unique_id IS NULL;