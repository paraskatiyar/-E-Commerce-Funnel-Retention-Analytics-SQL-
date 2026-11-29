-- ============================================================
-- 01_clean_data.sql
-- Purpose: Build a clean view of the UCI Online Retail data
-- (541,909 raw rows, UK online gift retailer, Dec 2010 - Dec 2011).
--
-- Cleaning rules (each one changes the answer, so each is explicit):
--   1. CustomerID must exist  -> can't segment an anonymous buyer
--   2. Drop cancellations     -> InvoiceNo starting with 'C'
--   3. Quantity > 0 and UnitPrice > 0 -> drop returns, adjustments, freebies
-- ============================================================

DROP VIEW IF EXISTS clean_tx;
CREATE VIEW clean_tx AS
SELECT
    InvoiceNo                                  AS invoice_no,
    StockCode                                  AS stock_code,
    CAST(CustomerID AS INTEGER)                AS customer_id,
    Country                                    AS country,
    Quantity                                   AS quantity,
    UnitPrice                                  AS unit_price,
    Quantity * UnitPrice                       AS revenue,
    InvoiceDate                                AS invoice_ts,
    DATE(InvoiceDate)                          AS invoice_date,
    STRFTIME('%Y-%m', InvoiceDate)             AS invoice_month
FROM transactions_raw
WHERE CustomerID IS NOT NULL
  AND InvoiceNo NOT LIKE 'C%'
  AND Quantity > 0
  AND UnitPrice > 0;

-- What each rule removed
SELECT
    (SELECT COUNT(*) FROM transactions_raw)                                   AS raw_rows,
    (SELECT COUNT(*) FROM transactions_raw WHERE CustomerID IS NULL)          AS missing_customer,
    (SELECT COUNT(*) FROM transactions_raw WHERE InvoiceNo LIKE 'C%')         AS cancellation_rows,
    (SELECT COUNT(*) FROM clean_tx)                                           AS clean_rows,
    (SELECT COUNT(DISTINCT customer_id) FROM clean_tx)                        AS customers,
    (SELECT COUNT(DISTINCT invoice_no) FROM clean_tx)                         AS invoices,
    (SELECT ROUND(SUM(revenue), 0) FROM clean_tx)                             AS total_revenue_gbp;
