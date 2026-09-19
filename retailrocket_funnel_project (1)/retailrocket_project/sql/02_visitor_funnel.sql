-- ============================================================
-- 02_visitor_funnel.sql
-- Purpose: The core product funnel -> View -> Add to Cart -> Transaction
-- measured at the VISITOR level: did this visitor ever perform
-- each event type, anywhere in the 4.5-month window?
-- ============================================================

WITH visitor_flags AS (
    SELECT
        visitorid,
        MAX(CASE WHEN event = 'view'        THEN 1 ELSE 0 END) AS did_view,
        MAX(CASE WHEN event = 'addtocart'   THEN 1 ELSE 0 END) AS did_cart,
        MAX(CASE WHEN event = 'transaction' THEN 1 ELSE 0 END) AS did_purchase
    FROM clean_events
    GROUP BY visitorid
)
SELECT
    SUM(did_view)                                              AS stage1_viewed,
    SUM(did_cart)                                               AS stage2_added_to_cart,
    SUM(did_purchase)                                           AS stage3_purchased,
    ROUND(100.0 * SUM(did_cart) / SUM(did_view), 3)              AS pct_view_to_cart,
    ROUND(100.0 * SUM(did_purchase) / SUM(did_cart), 2)          AS pct_cart_to_purchase,
    ROUND(100.0 * SUM(did_purchase) / SUM(did_view), 3)          AS pct_view_to_purchase
FROM visitor_flags;

-- ------------------------------------------------------------
-- Funnel cut by day of week (0=Sunday ... 6=Saturday)
-- Uses each visitor's FIRST event of the window to assign a
-- weekday cohort, then checks whether they ever progressed
-- further in the funnel (regardless of which day that happened).
-- ------------------------------------------------------------
WITH first_touch AS (
    SELECT
        visitorid,
        MIN(event_datetime) AS first_seen
    FROM clean_events
    GROUP BY visitorid
),
first_touch_weekday AS (
    SELECT
        ft.visitorid,
        STRFTIME('%w', ft.first_seen) AS weekday_num
    FROM first_touch ft
),
visitor_flags AS (
    SELECT
        visitorid,
        MAX(CASE WHEN event = 'addtocart'   THEN 1 ELSE 0 END) AS did_cart,
        MAX(CASE WHEN event = 'transaction' THEN 1 ELSE 0 END) AS did_purchase
    FROM clean_events
    GROUP BY visitorid
)
SELECT
    CASE ftw.weekday_num
        WHEN '0' THEN 'Sunday' WHEN '1' THEN 'Monday' WHEN '2' THEN 'Tuesday'
        WHEN '3' THEN 'Wednesday' WHEN '4' THEN 'Thursday' WHEN '5' THEN 'Friday'
        ELSE 'Saturday' END                                        AS first_visit_weekday,
    COUNT(*)                                                        AS new_visitors,
    SUM(vf.did_cart)                                                AS carted,
    SUM(vf.did_purchase)                                            AS purchased,
    ROUND(100.0 * SUM(vf.did_purchase) / COUNT(*), 3)               AS pct_new_visitor_to_purchase
FROM first_touch_weekday ftw
JOIN visitor_flags vf ON vf.visitorid = ftw.visitorid
GROUP BY ftw.weekday_num
ORDER BY ftw.weekday_num;
