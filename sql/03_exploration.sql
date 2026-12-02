-- 03_exploration.sql
-- Profilage des données brutes avant nettoyage
USE OlistDB;
GO

-- 1. Aperçu des commandes
SELECT TOP 10 * FROM raw.orders;

-- 2. Répartition des statuts de commande
SELECT order_status, COUNT(*) AS nb
FROM raw.orders
GROUP BY order_status
ORDER BY nb DESC;

-- 3. Période couverte
SELECT MIN(order_purchase_timestamp) AS premiere_commande,
       MAX(order_purchase_timestamp) AS derniere_commande
FROM raw.orders;

-- 4. Commandes sans date de livraison
SELECT COUNT(*) AS nb_sans_livraison
FROM raw.orders
WHERE NULLIF(order_delivered_customer_date, '') IS NULL;

-- 5. Unification client : commandes vs vrais clients
SELECT COUNT(DISTINCT customer_id)        AS nb_customer_id,
       COUNT(DISTINCT customer_unique_id) AS nb_clients_uniques
FROM raw.customers;

-- 6. Doublons dans les avis
SELECT COUNT(*) AS nb_review_id_en_double
FROM (
    SELECT review_id
    FROM raw.order_reviews
    GROUP BY review_id
    HAVING COUNT(*) > 1
) d;

-- 7. Produits sans catégorie
SELECT COUNT(*) AS nb_produits_sans_categorie
FROM raw.products
WHERE NULLIF(product_category_name, '') IS NULL;