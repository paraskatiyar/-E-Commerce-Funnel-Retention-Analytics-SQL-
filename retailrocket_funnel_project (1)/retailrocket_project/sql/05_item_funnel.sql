-- ============================================================
-- 05_item_funnel.sql
-- Purpose: Item-level funnel to find products with strong
-- interest (lots of views/carts) but abnormally high
-- cart-abandonment - the kind of insight a PM would act on
-- with a targeted nudge (price alert, low-stock warning, etc).
-- ============================================================

WITH item_stats AS (
    SELECT
        itemid,
        SUM(CASE WHEN event = 'view'        THEN 1 ELSE 0 END) AS views,
        SUM(CASE WHEN event = 'addtocart'   THEN 1 ELSE 0 END) AS carts,
        SUM(CASE WHEN event = 'transaction' THEN 1 ELSE 0 END) AS purchases
    FROM clean_events
    GROUP BY itemid
)
SELECT
    itemid,
    views,
    carts,
    purchases,
    ROUND(100.0 * carts / views, 2)                                   AS pct_view_to_cart,
    ROUND(100.0 * purchases / NULLIF(carts, 0), 2)                    AS pct_cart_to_purchase
FROM item_stats
WHERE carts >= 20                      -- enough volume to be meaningful
ORDER BY pct_cart_to_purchase ASC      -- worst cart->purchase conversion first
LIMIT 15;

-- ------------------------------------------------------------
-- For comparison: top-15 items by purchase volume, with their
-- full funnel, to contrast "high abandonment" vs "high performing"
-- ------------------------------------------------------------
WITH item_stats AS (
    SELECT
        itemid,
        SUM(CASE WHEN event = 'view'        THEN 1 ELSE 0 END) AS views,
        SUM(CASE WHEN event = 'addtocart'   THEN 1 ELSE 0 END) AS carts,
        SUM(CASE WHEN event = 'transaction' THEN 1 ELSE 0 END) AS purchases
    FROM clean_events
    GROUP BY itemid
)
SELECT
    itemid, views, carts, purchases,
    ROUND(100.0 * carts / views, 2)                 AS pct_view_to_cart,
    ROUND(100.0 * purchases / NULLIF(carts, 0), 2)  AS pct_cart_to_purchase
FROM item_stats
ORDER BY purchases DESC
LIMIT 15;
