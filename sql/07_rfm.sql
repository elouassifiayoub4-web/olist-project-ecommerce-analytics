-- 07_rfm.sql
-- Scoring RFM et segmentation client (couche Gold, prête pour l'activation CRM)
USE OlistDB;
GO

DROP TABLE IF EXISTS mart.customer_rfm;

-- Date de référence : le lendemain de la dernière commande du jeu de données
DECLARE @ref DATE = (
    SELECT DATEADD(day, 1, MAX(order_date))
    FROM mart.fact_order_items
);

WITH base AS (
    -- 1. Calcul des valeurs R, F, M par client unifié
    SELECT
        customer_unique_id,
        DATEDIFF(day, MAX(order_date), @ref) AS recency_days,
        COUNT(DISTINCT order_id)             AS frequency,
        SUM(price)                           AS monetary
    FROM mart.fact_order_items
    WHERE order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
),
scores AS (
    -- 2. Notes de 1 à 5
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,  -- récent = 5
        CASE WHEN frequency = 1 THEN 1
             WHEN frequency = 2 THEN 3
             ELSE 5 END                       AS f_score,       -- règle fixe
        NTILE(5) OVER (ORDER BY monetary ASC)  AS m_score        -- gros montant = 5
    FROM base
)
-- 3. Segmentation
SELECT
    *,
    CASE
        WHEN f_score >= 3 AND r_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN f_score >= 3                                   THEN 'Clients fideles'
        WHEN r_score >= 4 AND m_score >= 4                  THEN 'Nouveaux gros paniers'
        WHEN r_score >= 4                                   THEN 'Nouveaux clients'
        WHEN r_score <= 2 AND m_score >= 4                  THEN 'Gros clients a risque'
        WHEN r_score <= 2                                   THEN 'Clients perdus'
        ELSE 'A developper'
    END AS segment
INTO mart.customer_rfm
FROM scores;
GO

-- Synthèse par segment
SELECT
    segment,
    COUNT(*)                                                   AS nb_clients,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS decimal(5,2)) AS pct_clients,
    CAST(AVG(monetary) AS decimal(10,2))                       AS depense_moyenne,
    SUM(monetary)                                              AS ca_total
FROM mart.customer_rfm
GROUP BY segment
ORDER BY ca_total DESC;