# Olist E-Commerce Sales, Delivery & Retention Analytics

An end-to-end data analytics project built on the Olist Brazilian E-Commerce dataset using **PostgreSQL**, **Python**, and **Power BI**.

The goal was simple: take raw order, payment, item, and review CSVs, clean them properly in SQL, and build a 3-page interactive dashboard that answers real business questions around revenue, late deliveries, and repeat customers.

---

## Key Numbers at a Glance

- **Total GMV:** $15.74M
- **Total Orders:** ~98K
- **Average Order Value (AOV):** $160.26
- **On-Time Delivery Rate:** 91.89% *(Late: 8.11%)*
- **Average Review Score:** 4.09 / 5
- **Repeat Customer Rate:** 3.04%

---

## What's Inside the Dashboard

All three pages share synced **Customer State** and **Year** dropdown slicers.

### 1. Executive Overview
![Executive Overview](docs/executive_overview.png)
- Tracks monthly **GMV and Order volume** from `2016-09` through `2018-09` (with a clear peak in `2017-11` around Black Friday).
- Breaks down the top 4 **payment methods** by revenue — `credit_card` accounts for **78.38%** and `boleto` **18.15%** across the top methods ($15.58M).
- Ranks the **top 10 product categories** by item-level revenue, led by `health_beauty`, `watches_gifts`, `bed_bath_table`, `sports_leisure`, and `computers_accessories`.

### 2. Delivery & Logistics
![Delivery & Logistics](docs/delivery_logistics.png)
- Compares **late delivery rates across states**, showing the biggest delays in states like `AL`, `MA`, `PI`, `CE`, and `SE`, while states like `RO`, `AC`, and `AM` sit at the lower end.
- Shows the **review score drop** on late orders compared to on-time orders.
- Lists the **top 10 highest-risk categories** (filtered to categories with **500+ orders** so small categories with 20–30 orders don't distort the ranking). `electronics` (`9.81%`), `baby` (`9.18%`), and `office_furniture` (`9.17%`) sit at the top.

### 3. Customer Retention
![Customer Retention](docs/customer_retention.png)
- Highlights how low repeat purchasing is overall (**3.04%** repeat customer rate).
- Tracks **monthly order volume** over time.
- Ranks **repeat customer rate by state**, led by `AC`, `RO`, `RJ`, and `MT`.
- Shows order distribution across the top 4 payment methods (`credit_card`: ~73K / 75.92%, `boleto`: ~20K / 20.21%).

---

## Data Model & Challenges I Ran Into

The Power BI model uses a **Star Schema** centered on `vw_orders_clean`, connected to `Dim_Date` and the cleaned views (`vw_order_items_clean`, `vw_order_payments_clean`, `vw_order_reviews_clean`) using single-direction relationships.

A couple of real issues came up while building the visuals:

1. **Flat numbers across product categories:** Because relationships were one-way, filtering by `category_english` couldn't filter the orders or payments tables backwards—so every category initially showed the full store total (`$15.74M` / `98,207` orders). Instead of turning on bi-directional filtering (which risks double-counting on multi-category orders), I wrote targeted DAX measures using `CROSSFILTER(..., BOTH)` for `Category Orders`, `Category Late Delivery %`, and `Category Avg Review Score`, plus an item-level `Category Revenue` measure.
2. **Power BI's `Top N` filter order:** Putting a `Top 10` filter on `category_english` alongside `Category Orders >= 500` only left 2 rows, because Power BI picked the Top 10 *before* applying the 500-order cutoff. I solved this with a helper measure (`Late Delivery % (500+ Orders)`) that returns `BLANK()` under 500 orders so the ranking happens after the cutoff.

---

## Project Structure

```text
01-olist-ecommerce-analytics/
├── data/                              # Raw Olist CSV files (ignored in git if large)
├── docs/                              # Dashboard screenshots
├── powerbi/
│   └── olist_sales_delivery.pbix      # Power BI Desktop report & Star Schema model
├── scripts/
│   └── load_olist_to_postgres.py      # Loads CSVs into PostgreSQL
└── sql/
    ├── 01_create_tables.sql           # Table schemas
    ├── 02_data_audit.sql              # Nulls, duplicates & sanity checks
    ├── 03_cleaning_views.sql          # Cleaned analytical views
    ├── 04_sales_delivery_analysis.sql # Revenue & delivery SLA queries
    └── 05_retention_reviews_window.sql# Retention, reviews & window functions