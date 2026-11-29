-- ============================================================
-- 03_rfm_segmentation.sql
-- Purpose: Score every customer on Recency, Frequency, Monetary
-- and group them into actionable segments.
--
--   Recency   = days since last purchase, measured from the day
--               after the last date in the data (2011-12-10)
--   Frequency = number of distinct invoices
--   Monetary  = total revenue (GBP)
--
-- Each is scored 1-5 with NTILE(5): 5 = best.
-- For recency, FEWER days is better, so it is ordered DESC.
-- ============================================================

DROP TABLE IF EXISTS rfm;
CREATE TABLE rfm AS
WITH ref AS (
    SELECT DATE(MAX(invoice_date), '+1 day') AS ref_date FROM clean_tx
),
base AS (
    SELECT
        c.customer_id,
        CAST(JULIANDAY((SELECT ref_date FROM ref)) - JULIANDAY(MAX(c.invoice_date)) AS INT) AS recency_days,
        COUNT(DISTINCT c.invoice_no)                                                     AS frequency,
        ROUND(SUM(c.revenue), 2)                                                         AS monetary
    FROM clean_tx c
    GROUP BY c.customer_id
),
scored AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM base
)
SELECT
    *,
    CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT) AS rfm_code,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New / Promising'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'At Risk'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Hibernating / Lost'
        ELSE 'Need Attention'
    END AS segment
FROM scored;

-- Segment summary: size, behaviour, and share of revenue
SELECT
    segment,
    COUNT(*)                                                       AS customers,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM rfm), 1)        AS pct_customers,
    ROUND(AVG(recency_days), 0)                                    AS avg_recency_days,
    ROUND(AVG(frequency), 1)                                       AS avg_orders,
    ROUND(AVG(monetary), 0)                                        AS avg_spend_gbp,
    ROUND(100.0 * SUM(monetary) / (SELECT SUM(monetary) FROM rfm), 1) AS pct_revenue
FROM rfm
GROUP BY segment
ORDER BY pct_revenue DESC;
