# Online Retail: Repeat Purchase, RFM & Cohort Retention (SQL)

**Dataset:** UCI Online Retail (also on Kaggle). 541,909 invoice lines from a UK online gift retailer, Dec 2010 to Dec 2011.

**Goal:** Where do customers drop off after their first purchase, which customers drive revenue, and how does retention evolve by acquisition month? All analysis in SQL (SQLite).

This is the transactional (post-purchase) half of the project. The clickstream (pre-purchase) half on RetailRocket is in the main folder of this repo.

---

## 1. Cleaning (`sql/01_clean_data.sql`)

| Step | Rows |
|---|---:|
| Raw rows | 541,909 |
| Missing CustomerID (can't segment, dropped) | 135,080 |
| Cancellation rows (InvoiceNo starts with "C") | 9,288 |
| Also dropped: Quantity ≤ 0 or UnitPrice ≤ 0 | |
| **Clean rows** | **397,884** |

Clean data: **4,338 customers, 18,532 invoices, about £8.9M revenue.**

## 2. Repeat-purchase funnel (`sql/02_repeat_purchase_funnel.sql`)

| Orders placed | Customers | % of all | Drop from previous |
|---|---:|---:|---:|
| 1+ | 4,338 | 100% | |
| 2+ | 2,845 | 65.6% | **34.4%** |
| 3+ | 2,010 | 46.3% | 29.4% |
| 5+ | 1,114 | 25.7% | 44.6% |
| 10+ | 391 | 9.0% | 64.9% |

**34% of customers never place a second order.** The first-to-second purchase step is the key loyalty lever: a customer who reaches order 2 is much more likely to reach order 3.

![Repeat purchase funnel](output/repeat_purchase_funnel.png)

## 3. RFM segmentation (`sql/03_rfm_segmentation.sql`)

Recency = days since last purchase (from 2011-12-10), Frequency = distinct invoices, Monetary = total revenue. Each is scored 1 to 5 with `NTILE(5)`. Recency is ordered descending, so fewer days = higher score.

| Segment | Customers | % customers | Avg recency (days) | Avg orders | Avg spend (£) | % revenue |
|---|---:|---:|---:|---:|---:|---:|
| Champions | 1,006 | 23.2% | 13 | 10.7 | 5,827 | **65.8%** |
| Loyal | 947 | 21.8% | 35 | 3.8 | 1,562 | 16.6% |
| At Risk | 649 | 15.0% | 149 | 3.4 | 1,377 | 10.0% |
| Hibernating / Lost | 1,087 | 25.1% | 218 | 1.1 | 415 | 5.1% |
| Need Attention | 341 | 7.9% | 52 | 1.1 | 382 | 1.5% |
| New / Promising | 308 | 7.1% | 18 | 1.3 | 306 | 1.1% |

**23% of customers (Champions) generate 66% of revenue.** "At Risk" customers (used to buy often, now 149 days silent) hold 10% of revenue and are the clearest win-back target.

![RFM segments](output/rfm_segments.png)

## 4. Monthly cohort retention (`sql/04_cohort_retention.sql`)

Cohort = month of first purchase. Retention = % of the cohort that buys again N months later.

- Month-1 retention for 2011 cohorts sits around **15 to 24%**: most new customers don't come back the next month.
- The Dec 2010 cohort retains far better (about 35 to 40%). This is partly because the data starts in Dec 2010, so that "cohort" includes existing loyal customers, not only new ones (left-censoring).
- The last value in every row is low because **Dec 2011 has only 9 days of data**. It's a partial month, not a real drop.

![Cohort retention](output/cohort_retention_heatmap.png)

---

## Known limitations
- About 25% of rows have no CustomerID and are excluded, so results describe identified customers only.
- Dec 2010 cohort is contaminated by pre-existing customers; Dec 2011 is a partial month.
- RFM segment rules are a judgement call; NTILE splits ties arbitrarily at boundaries.

## Reproduce
```
python load_data.py online_retail.csv   # builds online_retail.db
# then run sql/01 -> 04 in order
```

## Files
```
sql/
  01_clean_data.sql
  02_repeat_purchase_funnel.sql
  03_rfm_segmentation.sql
  04_cohort_retention.sql
output/
  *.csv       <- every query's real output
  repeat_purchase_funnel.png, rfm_segments.png, cohort_retention_heatmap.png
load_data.py
```
