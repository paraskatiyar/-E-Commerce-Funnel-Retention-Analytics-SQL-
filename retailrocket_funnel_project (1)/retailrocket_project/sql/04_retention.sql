-- ============================================================
-- 04_retention.sql
-- Purpose: Day-1 / Day-7 / Day-30 return-visitor retention.
-- For each visitor, "Day N retention" = did they generate any
-- event on a calendar day that is exactly N days after
-- their very first event?
-- Computed via a self-join against each visitor's first-seen date.
-- ============================================================

WITH first_seen AS (
    SELECT
        visitorid,
        MIN(event_date) AS acquisition_date
    FROM clean_events
    GROUP BY visitorid
),
visitor_days AS (
    SELECT DISTINCT
        visitorid,
        event_date
    FROM clean_events
),
joined AS (
    SELECT
        fs.visitorid,
        fs.acquisition_date,
        vd.event_date,
        CAST(JULIANDAY(vd.event_date) - JULIANDAY(fs.acquisition_date) AS INT) AS day_offset
    FROM first_seen fs
    JOIN visitor_days vd ON vd.visitorid = fs.visitorid
)
SELECT
    (SELECT COUNT(*) FROM first_seen)                                            AS total_visitors,
    SUM(CASE WHEN day_offset = 1  THEN 1 ELSE 0 END)                             AS returned_day1,
    SUM(CASE WHEN day_offset = 7  THEN 1 ELSE 0 END)                             AS returned_day7,
    SUM(CASE WHEN day_offset = 30 THEN 1 ELSE 0 END)                             AS returned_day30,
    ROUND(100.0 * SUM(CASE WHEN day_offset = 1  THEN 1 ELSE 0 END) / (SELECT COUNT(*) FROM first_seen), 2) AS pct_day1,
    ROUND(100.0 * SUM(CASE WHEN day_offset = 7  THEN 1 ELSE 0 END) / (SELECT COUNT(*) FROM first_seen), 2) AS pct_day7,
    ROUND(100.0 * SUM(CASE WHEN day_offset = 30 THEN 1 ELSE 0 END) / (SELECT COUNT(*) FROM first_seen), 2) AS pct_day30
FROM joined;

-- ------------------------------------------------------------
-- Weekly cohort retention curve (Week 0-8), for a richer chart.
-- Cohort = ISO week of a visitor's first-ever event. Week offset
-- is computed as an integer day-difference / 7, avoiding SQLite's
-- inability to parse a "%Y-%W" label back into a real date.
-- ------------------------------------------------------------
WITH first_seen AS (
    SELECT
        visitorid,
        MIN(event_date) AS acquisition_date
    FROM clean_events
    GROUP BY visitorid
),
first_seen_labeled AS (
    SELECT
        visitorid,
        acquisition_date,
        -- label cohort by the Monday that starts its week:
        -- %w gives 0=Sun..6=Sat; (%w+6)%7 = days since the most recent Monday
        DATE(acquisition_date,
             '-' || ((CAST(STRFTIME('%w', acquisition_date) AS INT) + 6) % 7) || ' days'
        ) AS cohort_week_start
    FROM first_seen
),
visitor_days AS (
    SELECT DISTINCT visitorid, event_date FROM clean_events
),
week_index AS (
    SELECT
        fsl.visitorid,
        fsl.cohort_week_start,
        CAST((JULIANDAY(vd.event_date) - JULIANDAY(fsl.cohort_week_start)) / 7 AS INT) AS week_offset
    FROM first_seen_labeled fsl
    JOIN visitor_days vd ON vd.visitorid = fsl.visitorid
),
cohort_sizes AS (
    SELECT cohort_week_start, COUNT(*) AS cohort_size
    FROM first_seen_labeled
    GROUP BY cohort_week_start
)
SELECT
    wi.cohort_week_start,
    cs.cohort_size,
    wi.week_offset,
    COUNT(DISTINCT wi.visitorid)                                 AS active_visitors,
    ROUND(100.0 * COUNT(DISTINCT wi.visitorid) / cs.cohort_size, 2) AS retention_pct
FROM week_index wi
JOIN cohort_sizes cs ON cs.cohort_week_start = wi.cohort_week_start
WHERE wi.week_offset BETWEEN 0 AND 8
GROUP BY wi.cohort_week_start, wi.week_offset
ORDER BY wi.cohort_week_start, wi.week_offset;
