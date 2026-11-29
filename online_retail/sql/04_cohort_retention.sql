-- ============================================================
-- 04_cohort_retention.sql
-- Purpose: Monthly acquisition cohorts.
-- Cohort = month of a customer's first purchase.
-- Month offset = months between that and each later purchase month.
-- Retention = % of the cohort that bought again in month N.
-- ============================================================

WITH first_purchase AS (
    SELECT customer_id, MIN(invoice_month) AS cohort_month
    FROM clean_tx
    GROUP BY customer_id
),
activity AS (
    SELECT DISTINCT customer_id, invoice_month FROM clean_tx
),
indexed AS (
    SELECT
        f.cohort_month,
        a.customer_id,
        (CAST(SUBSTR(a.invoice_month, 1, 4) AS INT) - CAST(SUBSTR(f.cohort_month, 1, 4) AS INT)) * 12
      + (CAST(SUBSTR(a.invoice_month, 6, 2) AS INT) - CAST(SUBSTR(f.cohort_month, 6, 2) AS INT)) AS month_offset
    FROM activity a
    JOIN first_purchase f ON f.customer_id = a.customer_id
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_customers
    FROM first_purchase
    GROUP BY cohort_month
)
SELECT
    i.cohort_month,
    cs.cohort_customers,
    i.month_offset,
    COUNT(DISTINCT i.customer_id)                                        AS active_customers,
    ROUND(100.0 * COUNT(DISTINCT i.customer_id) / cs.cohort_customers, 1) AS retention_pct
FROM indexed i
JOIN cohort_size cs ON cs.cohort_month = i.cohort_month
GROUP BY i.cohort_month, i.month_offset
ORDER BY i.cohort_month, i.month_offset;
