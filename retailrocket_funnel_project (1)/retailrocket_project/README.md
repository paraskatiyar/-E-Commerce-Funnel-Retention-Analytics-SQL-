# RetailRocket Clickstream Funnel & Retention Analysis (SQL)

**Dataset:** [RetailRocket E-commerce Dataset](https://www.kaggle.com/datasets/retailrocket/ecommerce-dataset) — 2,756,101 real anonymized clickstream events (`view`, `addtocart`, `transaction`) from 1,407,580 visitors on a live e-commerce site, May–Sep 2015 (4.5 months). Only `events.csv` was used.

**Goal:** Analyze the true multi-step behavioral funnel (View → Cart → Purchase) at both the visitor level and the session level, quantify return-visitor retention, and surface product-level drop-off — all in SQL.

This is a companion to my [Online Retail funnel project](../sql_project) — that one used transactional (post-purchase) data; this one uses pre-purchase clickstream/behavioral data, which is the format Project Aurora's segmentation logic was actually designed to run on.

---

## 1. Data
Raw events: `2,756,101` rows — `2,664,312 views`, `69,332 addtocart`, `22,457 transaction`. No nulls, no cleaning required beyond type casting (unlike the Online Retail dataset). Timestamps are UNIX epoch ms, converted to real datetimes at load.

## 2. Visitor-Level Funnel (`sql/02_visitor_funnel.sql`)
Did each of the 1.4M visitors ever view, cart, and purchase — anywhere in the 4.5-month window?

| Stage | Visitors | Conversion from previous stage |
|---|---|---|
| Viewed | 1,404,179 | — |
| Added to Cart | 37,722 | **2.69%** |
| Purchased | 11,719 | 31.07% |

Overall view→purchase: **0.84%**. As expected for browse-heavy e-commerce, the big drop is View→Cart (97%+ of viewers never add anything to a cart) — very different from the Online Retail funnel, where the biggest drop was between 1st and 2nd purchase. This is the real "top of funnel vs. loyalty" contrast worth explaining in interviews.

![Visitor Funnel](output/visitor_funnel_chart.png)

**Weekday cut:** conversion (new visitor → ever purchased) is meaningfully higher for visitors who first arrived on a **weekday (0.76%–0.95%)** vs. a **weekend (0.62%–0.69%, Saturday lowest)** — a pattern that would directly inform *when* to run acquisition campaigns or push notifications.

![Weekday Conversion](output/weekday_conversion_chart.png)

## 3. Session-Level Funnel (`sql/03_sessionization_funnel.sql`)
The raw data has **no session ID** — I built one using pure SQL window functions: a new session starts after 30+ minutes of visitor inactivity (industry-standard timeout), implemented with `LAG()` + a running `SUM()` over ordered timestamps (no procedural loop).

| | |
|---|---|
| Total sessions | 1,761,676 |
| Avg. events / session | 1.56 |
| Sessions reaching cart | 43,924 (2.49%) |
| Sessions reaching purchase | 14,297 (0.81%) |
| Cart → Purchase (per session) | **32.55%** |

Note this is the query I'd point to first in an interview — sessionizing raw event logs from scratch with window functions is a very common real-world SQL interview task, and this project actually does it.

## 4. Return-Visitor Retention (`sql/04_retention.sql`)
Day-N retention = % of visitors who generated *any* event exactly N days after their first-ever event.

| Day 1 | Day 7 | Day 30 |
|---|---|---|
| 2.76% | 0.54% | 0.13% |

Retention decays extremely fast — consistent with an anonymous, cookie-based visitor ID (no login), where most "visitors" are one-time or infrequent browsers rather than a logged-in user base. I also built a full weekly cohort retention triangle (`output/weekly_cohort_heatmap.png`) — visible in every single cohort, Week 0→1 retention is already down to 3–10%, meaning any re-engagement lever (notification, retargeting) needs to fire within days, not weeks, to have a chance of working.

![Cohort Retention](output/weekly_cohort_heatmap.png)

## 5. Item-Level Funnel (`sql/05_item_funnel.sql`)
Aggregated views/carts/purchases per item to find both the highest-abandonment products (many carts, ~0% converting to purchase — 5 items had 20+ carts and **zero** purchases) and the top sellers.

![Top Items](output/top_items_chart.png)

**Data-quality note (worth mentioning if asked):** a few items show cart→purchase conversion **over 100%** (e.g., item `213834`: 17 carts, 92 purchases). This isn't a bug — it means some visitors purchased without a logged `addtocart` event in this window (e.g., re-purchase of a previously carted item outside the tracked period, or a direct-buy flow). Flagging this instead of silently averaging over it is itself a useful analyst instinct.

---

## Tech stack
SQL (SQLite dialect — CTEs, window functions: `LAG`, `NTILE`-style running `SUM`, self-joins), Python (pandas for load, matplotlib for charts).

## Files
```
sql/
  01_clean_data.sql
  02_visitor_funnel.sql
  03_sessionization_funnel.sql   <- sessionizes raw clickstream from scratch
  04_retention.sql
  05_item_funnel.sql
output/
  *.csv                           <- every query's real output
  visitor_funnel_chart.png, weekday_conversion_chart.png,
  weekly_cohort_heatmap.png, top_items_chart.png
```

## Reproducing the database
The SQLite db (~250MB with indexes) isn't included in this package. To rebuild it:
```python
import pandas as pd, sqlite3
df = pd.read_csv('events.csv')  # download from Kaggle: retailrocket/ecommerce-dataset
df['event_datetime'] = pd.to_datetime(df['timestamp'], unit='ms')
conn = sqlite3.connect('retailrocket.db')
df.to_sql('events_raw', conn, if_exists='replace', index=False)
conn.execute("CREATE INDEX idx_visitor ON events_raw(visitorid)")
conn.execute("CREATE INDEX idx_event ON events_raw(event)")
conn.execute("CREATE INDEX idx_ts ON events_raw(timestamp)")
conn.commit()
```
Then run the `.sql` files in order (01 → 05) against `retailrocket.db`.
