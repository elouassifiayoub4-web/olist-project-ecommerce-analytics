-- 04_staging.sql
-- Couche Silver : typage, nettoyage, harmonisation
USE OlistDB;
GO

-- CUSTOMERS : villes en minuscules, espaces retirés
DROP TABLE IF EXISTS staging.customers;
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    LOWER(TRIM(customer_city))                          AS customer_city,
    UPPER(TRIM(REPLACE(customer_state, CHAR(13), '')))  AS customer_state
INTO staging.customers
FROM raw.customers;
GO

-- ORDERS : conversion des textes en dates
DROP TABLE IF EXISTS staging.orders;
SELECT
    order_id,
    customer_id,
    order_status,
    TRY_CONVERT(datetime2(0), NULLIF(order_purchase_timestamp, ''))      AS order_purchase_timestamp,
    TRY_CONVERT(datetime2(0), NULLIF(order_approved_at, ''))             AS order_approved_at,
    TRY_CONVERT(datetime2(0), NULLIF(order_delivered_carrier_date, ''))  AS order_delivered_carrier_date,
    TRY_CONVERT(datetime2(0), NULLIF(order_delivered_customer_date, '')) AS order_delivered_customer_date,
    TRY_CONVERT(datetime2(0), NULLIF(REPLACE(order_estimated_delivery_date, CHAR(13), ''), '')) AS order_estimated_delivery_date
INTO staging.orders
FROM raw.orders;
GO

-- ORDER_ITEMS : prix en nombres décimaux
DROP TABLE IF EXISTS staging.order_items;
SELECT
    order_id,
    TRY_CONVERT(int, order_item_id)                     AS order_item_id,
    product_id,
    seller_id,
    TRY_CONVERT(datetime2(0), NULLIF(shipping_limit_date, '')) AS shipping_limit_date,
    TRY_CONVERT(decimal(10,2), price)                   AS price,
    TRY_CONVERT(decimal(10,2), NULLIF(REPLACE(freight_value, CHAR(13), ''), '')) AS freight_value
INTO staging.order_items
FROM raw.order_items;
GO

-- ORDER_PAYMENTS
DROP TABLE IF EXISTS staging.order_payments;
SELECT
    order_id,
    TRY_CONVERT(int, payment_sequential)                AS payment_sequential,
    payment_type,
    TRY_CONVERT(int, payment_installments)              AS payment_installments,
    TRY_CONVERT(decimal(10,2), NULLIF(REPLACE(payment_value, CHAR(13), ''), '')) AS payment_value
INTO staging.order_payments
FROM raw.order_payments;
GO

-- ORDER_REVIEWS : note en entier, commentaires vides passés à NULL
DROP TABLE IF EXISTS staging.order_reviews;
SELECT
    review_id,
    order_id,
    TRY_CONVERT(int, review_score)                      AS review_score,
    NULLIF(TRIM(review_comment_title), '')              AS review_comment_title,
    NULLIF(TRIM(review_comment_message), '')            AS review_comment_message,
    TRY_CONVERT(datetime2(0), NULLIF(review_creation_date, ''))  AS review_creation_date,
    TRY_CONVERT(datetime2(0), NULLIF(REPLACE(review_answer_timestamp, CHAR(13), ''), '')) AS review_answer_timestamp
INTO staging.order_reviews
FROM raw.order_reviews;
GO

-- PRODUCTS : catégorie traduite en anglais, "unknown" si vide
DROP TABLE IF EXISTS staging.products;
SELECT
    p.product_id,
    COALESCE(
        NULLIF(REPLACE(t.product_category_name_english, CHAR(13), ''), ''),
        NULLIF(p.product_category_name, ''),
        'unknown'
    )                                                   AS product_category,
    TRY_CONVERT(int, p.product_photos_qty)              AS product_photos_qty,
    TRY_CONVERT(int, p.product_weight_g)                AS product_weight_g,
    TRY_CONVERT(int, p.product_length_cm)               AS product_length_cm,
    TRY_CONVERT(int, p.product_height_cm)               AS product_height_cm,
    TRY_CONVERT(int, NULLIF(REPLACE(p.product_width_cm, CHAR(13), ''), '')) AS product_width_cm
INTO staging.products
FROM raw.products p
LEFT JOIN raw.category_translation t
    ON p.product_category_name = t.product_category_name;
GO

-- SELLERS
DROP TABLE IF EXISTS staging.sellers;
SELECT
    seller_id,
    seller_zip_code_prefix,
    LOWER(TRIM(seller_city))                            AS seller_city,
    UPPER(TRIM(REPLACE(seller_state, CHAR(13), '')))    AS seller_state
INTO staging.sellers
FROM raw.sellers;
GO

-- GEOLOCATION : 1 million de lignes ramenées à 1 ligne par code postal
DROP TABLE IF EXISTS staging.geolocation;
SELECT
    geolocation_zip_code_prefix                         AS zip_code_prefix,
    AVG(TRY_CONVERT(float, geolocation_lat))            AS lat,
    AVG(TRY_CONVERT(float, geolocation_lng))            AS lng,
    MIN(LOWER(TRIM(geolocation_city)))                  AS city,
    MIN(UPPER(TRIM(REPLACE(geolocation_state, CHAR(13), '')))) AS state
INTO staging.geolocation
FROM raw.geolocation
GROUP BY geolocation_zip_code_prefix;
GO

-- CONTRÔLE QUALITÉ
SELECT 'customers' AS table_name, COUNT(*) AS nb_lignes FROM staging.customers
UNION ALL SELECT 'orders',         COUNT(*) FROM staging.orders
UNION ALL SELECT 'order_items',    COUNT(*) FROM staging.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM staging.order_payments
UNION ALL SELECT 'order_reviews',  COUNT(*) FROM staging.order_reviews
UNION ALL SELECT 'products',       COUNT(*) FROM staging.products
UNION ALL SELECT 'sellers',        COUNT(*) FROM staging.sellers
UNION ALL SELECT 'geolocation',    COUNT(*) FROM staging.geolocation;

-- Vérifie que les conversions ont fonctionné (doit renvoyer 0)
SELECT COUNT(*) AS dates_achat_non_converties FROM staging.orders WHERE order_purchase_timestamp IS NULL;
SELECT COUNT(*) AS prix_non_convertis        FROM staging.order_items WHERE price IS NULL;