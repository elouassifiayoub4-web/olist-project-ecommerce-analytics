-- 06_analyses.sql
-- Questions métier sur le modèle en étoile
USE OlistDB;
GO

-- Q1. KPI globaux (hors commandes annulées / indisponibles)
SELECT
    SUM(price)                            AS ca_total,
    COUNT(DISTINCT order_id)              AS nb_commandes,
    COUNT(DISTINCT customer_unique_id)    AS nb_clients,
    SUM(price) / COUNT(DISTINCT order_id) AS panier_moyen
FROM mart.fact_order_items
WHERE order_status NOT IN ('canceled', 'unavailable');

-- Q2. Évolution du CA par mois
SELECT
    d.year_month,
    SUM(f.price)               AS ca,
    COUNT(DISTINCT f.order_id) AS nb_commandes
FROM mart.fact_order_items f
JOIN mart.dim_date d ON d.date_key = f.order_date
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY d.year_month
ORDER BY d.year_month;

-- Q3. Top 10 des catégories par CA
SELECT TOP 10
    p.product_category,
    SUM(f.price) AS ca,
    COUNT(*)     AS nb_articles_vendus
FROM mart.fact_order_items f
JOIN mart.dim_product p ON p.product_id = f.product_id
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.product_category
ORDER BY ca DESC;

-- Q4. Délai moyen de livraison et taux de retard
SELECT
    AVG(CAST(delivery_days AS decimal(6,2))) AS delai_moyen_jours,
    AVG(CAST(is_late AS decimal(5,4))) * 100 AS pct_commandes_en_retard
FROM (
    SELECT DISTINCT order_id, delivery_days, is_late
    FROM mart.fact_order_items
    WHERE order_status = 'delivered' AND delivery_days IS NOT NULL
) o;

-- Q5. Le retard fait-il baisser la note client ?
SELECT
    CASE is_late WHEN 1 THEN 'En retard' ELSE 'A l''heure' END AS livraison,
    COUNT(*)          AS nb_commandes,
    AVG(review_score) AS note_moyenne
FROM (
    SELECT DISTINCT order_id, is_late, review_score
    FROM mart.fact_order_items
    WHERE order_status = 'delivered'
      AND is_late IS NOT NULL
      AND review_score IS NOT NULL
) o
GROUP BY is_late;

-- Q6. Taux de réachat
WITH c AS (
    SELECT customer_unique_id, COUNT(DISTINCT order_id) AS nb_commandes
    FROM mart.fact_order_items
    WHERE order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
)
SELECT
    COUNT(*)                                          AS nb_clients,
    SUM(CASE WHEN nb_commandes > 1 THEN 1 ELSE 0 END) AS clients_recurrents,
    CAST(100.0 * SUM(CASE WHEN nb_commandes > 1 THEN 1 ELSE 0 END) / COUNT(*)
         AS decimal(5,2))                             AS taux_reachat_pct
FROM c;

-- Q7. Top 10 des États par CA
SELECT TOP 10
    c.customer_state,
    SUM(f.price)                         AS ca,
    COUNT(DISTINCT f.customer_unique_id) AS nb_clients
FROM mart.fact_order_items f
JOIN mart.dim_customer c ON c.customer_unique_id = f.customer_unique_id
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY c.customer_state
ORDER BY ca DESC;