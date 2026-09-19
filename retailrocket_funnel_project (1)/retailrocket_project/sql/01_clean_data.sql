-- ============================================================
-- 01_clean_data.sql
-- Purpose: Build a clean, typed view of the raw RetailRocket
-- clickstream events.
--
-- Notes on the source data:
--   - event ∈ {'view', 'addtocart', 'transaction'}
--   - transactionid is only populated for 'transaction' events
--   - timestamps are UNIX epoch milliseconds; event_datetime is
--     already materialized as an ISO datetime column at load time
-- ============================================================

DROP VIEW IF EXISTS clean_events;

CREATE VIEW clean_events AS
SELECT
    visitorid,
    itemid,
    event,
    transactionid,
    event_datetime,
    DATE(event_datetime)                        AS event_date,
    STRFTIME('%Y-%m', event_datetime)            AS event_month,
    STRFTIME('%w', event_datetime)               AS weekday_num,   -- 0=Sunday
    CAST(STRFTIME('%H', event_datetime) AS INT)  AS event_hour
FROM events_raw;

-- Sanity check
SELECT
    (SELECT COUNT(*) FROM events_raw)  AS raw_rows,
    (SELECT COUNT(*) FROM clean_events) AS clean_rows,
    (SELECT COUNT(DISTINCT visitorid) FROM clean_events) AS unique_visitors,
    (SELECT MIN(event_date) FROM clean_events) AS first_date,
    (SELECT MAX(event_date) FROM clean_events) AS last_date;
