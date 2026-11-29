"""Load the UCI Online Retail CSV into SQLite so the .sql files can run.

Dataset: UCI Online Retail (541,909 rows), also on Kaggle.
Usage:  python load_data.py online_retail.csv
Then run sql/01 -> 04 in order against online_retail.db.
"""
import sqlite3
import sys

import pandas as pd

path = sys.argv[1] if len(sys.argv) > 1 else "online_retail.csv"
df = pd.read_csv(path, dtype={"InvoiceNo": str, "StockCode": str, "CustomerID": "Int64"},
                 encoding="latin-1")
df["InvoiceDate"] = pd.to_datetime(df["InvoiceDate"]).dt.strftime("%Y-%m-%d %H:%M:%S")

con = sqlite3.connect("online_retail.db")
df.to_sql("transactions_raw", con, if_exists="replace", index=False)
con.execute("CREATE INDEX IF NOT EXISTS idx_customer ON transactions_raw(CustomerID)")
con.commit()
print(f"Loaded {len(df):,} rows into online_retail.db")
