-- ============================================================
-- 02_repeat_purchase_funnel.sql
-- Purpose: The loyalty funnel. Of customers who bought once,
-- how many came back for a 2nd, 3rd, 5th order?
-- An "order" is a distinct invoice.
-- ============================================================

WITH orders_per_customer AS (
    SELECT customer_id, COUNT(DISTINCT invoice_no) AS n_orders
    FROM clean_tx
    GROUP BY customer_id
),
funnel AS (
    SELECT 1 AS stage, '1+ orders' AS label, SUM(n_orders >= 1) AS customers FROM orders_per_customer
    UNION ALL SELECT 2, '2+ orders',  SUM(n_orders >= 2)  FROM orders_per_customer
    UNION ALL SELECT 3, '3+ orders',  SUM(n_orders >= 3)  FROM orders_per_customer
    UNION ALL SELECT 4, '5+ orders',  SUM(n_orders >= 5)  FROM orders_per_customer
    UNION ALL SELECT 5, '10+ orders', SUM(n_orders >= 10) FROM orders_per_customer
)
SELECT
    stage,
    label,
    customers,
    ROUND(100.0 * customers / FIRST_VALUE(customers) OVER (ORDER BY stage), 2)   AS pct_of_all_customers,
    ROUND(100.0 * (1 - 1.0 * customers / LAG(customers) OVER (ORDER BY stage)), 2) AS pct_drop_from_previous
FROM funnel
ORDER BY stage;
