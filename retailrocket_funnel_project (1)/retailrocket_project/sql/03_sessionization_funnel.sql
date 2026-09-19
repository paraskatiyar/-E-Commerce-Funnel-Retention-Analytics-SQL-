-- ============================================================
-- 03_sessionization_funnel.sql
-- Purpose: The raw data has no session_id, so we build one.
-- A new session starts whenever a visitor has been inactive
-- for 30+ minutes (industry-standard session-timeout rule).
-- Implemented purely with window functions (LAG + running SUM),
-- no procedural loop needed.
-- ============================================================

WITH ordered_events AS (
    SELECT
        visitorid,
        itemid,
        event,
        event_datetime,
        LAG(event_datetime) OVER (
            PARTITION BY visitorid ORDER BY event_datetime
        ) AS prev_event_datetime
    FROM clean_events
),
gaps AS (
    SELECT
        *,
        CASE
            WHEN prev_event_datetime IS NULL THEN 1
            WHEN (JULIANDAY(event_datetime) - JULIANDAY(prev_event_datetime)) * 24 * 60 > 30
                THEN 1
            ELSE 0
        END AS is_new_session
    FROM ordered_events
),
sessions AS (
    SELECT
        *,
        SUM(is_new_session) OVER (
            PARTITION BY visitorid ORDER BY event_datetime
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS session_seq
    FROM gaps
),
session_summary AS (
    SELECT
        visitorid,
        session_seq,
        visitorid || '-' || session_seq                              AS session_id,
        MIN(event_datetime)                                          AS session_start,
        MAX(event_datetime)                                          AS session_end,
        COUNT(*)                                                     AS n_events,
        SUM(CASE WHEN event = 'view' THEN 1 ELSE 0 END)              AS n_views,
        MAX(CASE WHEN event = 'addtocart' THEN 1 ELSE 0 END)         AS reached_cart,
        MAX(CASE WHEN event = 'transaction' THEN 1 ELSE 0 END)       AS reached_purchase
    FROM sessions
    GROUP BY visitorid, session_seq
)
-- Overall session-level funnel
SELECT
    COUNT(*)                                                          AS total_sessions,
    ROUND(AVG(n_events), 2)                                           AS avg_events_per_session,
    SUM(reached_cart)                                                 AS sessions_with_cart,
    SUM(reached_purchase)                                             AS sessions_with_purchase,
    ROUND(100.0 * SUM(reached_cart) / COUNT(*), 3)                    AS pct_sessions_to_cart,
    ROUND(100.0 * SUM(reached_purchase) / SUM(reached_cart), 2)       AS pct_cart_sessions_to_purchase,
    ROUND(100.0 * SUM(reached_purchase) / COUNT(*), 3)                AS pct_sessions_to_purchase
FROM session_summary;
