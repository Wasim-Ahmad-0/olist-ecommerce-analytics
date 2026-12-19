# Olist E-Commerce Sales, Delivery & Retention Analytics

An end-to-end data analytics project built on the Olist Brazilian E-Commerce dataset using **PostgreSQL**, **Python**, and **Power BI**.

The goal was simple: take raw order, payment, item, and review CSVs, clean them properly in SQL, and build a 3-page interactive dashboard that answers real business questions around revenue, late deliveries, and repeat customers.

---

## Key Numbers at a Glance

- **Total GMV:** R$15.74M
- **Total Orders:** ~98K
- **Average Order Value (AOV):** R$160.26
- **On-Time Delivery Rate:** 91.89% *(Late: 8.11%)*
- **Average Review Score:** 4.09 / 5
- **Repeat Customer Rate:** 3.04%

---

## What's Inside the Dashboard

All three pages share synced **Customer State** and **Year** dropdown slicers.

### 1. Executive Overview
![Executive Overview](docs/executive_overview.png)
- Tracks monthly **GMV and Order volume** from `2016-09` through `2018-09` (with a clear peak in `2017-11` around Black Friday).
- Breaks down the top 4 **payment methods** by revenue — `credit_card` accounts for **78.38%** and `boleto` **18.15%** across the top methods (R$15.58M).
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

## Key Recommendations

- **Target Northeast logistics bottlenecks first:** States like `AL`, `MA`, `PI`, `CE`, and `SE` have the highest late delivery rates, and late orders drag down customer review scores sharply. Olist should review carrier SLAs and consider regional fulfillment hubs or adjusted delivery estimates for these routes.
- **Investigate high-volume, high-risk categories:** `electronics` (9.81%), `baby` (9.18%), and `office_furniture` (9.17%) combine high order volume with above-average delays. Auditing seller dispatch times and packaging/freight partners in these categories will have the biggest impact on customer satisfaction.
- **Build a post-purchase retention loop:** With only a **3.04%** repeat customer rate, Olist is relying heavily on acquiring new buyers. Testing post-delivery follow-ups, loyalty incentives, or time-limited discount vouchers (especially tied to on-time orders and top-selling categories like `health_beauty` and `watches_gifts`) could lift repeat purchases.
- **Protect peak-season capacity:** The sharp **Black Friday (`2017-11`)** spike shows demand surges quickly. Pre-allocating carrier capacity and setting conservative delivery promises before November can prevent late-delivery spikes from hurting reviews.

---

## Data Model & Challenges I Ran Into

The Power BI model uses a **Star Schema** centered on `vw_orders_clean`, connected to `Dim_Date` and the cleaned views (`vw_order_items_clean`, `vw_order_payments_clean`, `vw_order_reviews_clean`) using single-direction relationships.

A couple of real issues came up while building the visuals:

1. **Flat numbers across product categories:** Because relationships were one-way, filtering by `category_english` couldn't filter the orders or payments tables backwards—so every category initially showed the full store total (`R$15.74M` / `98,207` orders). Instead of turning on bi-directional filtering (which risks double-counting on multi-category orders), I wrote targeted DAX measures using `CROSSFILTER(..., BOTH)` for `Category Orders`, `Category Late Delivery %`, and `Category Avg Review Score`, plus an item-level `Category Revenue` measure.
2. **Power BI's `Top N` filter order:** Putting a `Top 10` filter on `category_english` alongside `Category Orders >= 500` only left 2 rows, because Power BI picked the Top 10 *before* applying the 500-order cutoff. I solved this with a helper measure (`Late Delivery % (500+ Orders)`) that returns `BLANK()` under 500 orders so the ranking happens after the cutoff.
3. **Counting true repeat customers (`customer_unique_id` vs. `customer_id`):** In the Olist dataset, every single order generates a brand-new `customer_id`, so grouping by `customer_id` would wrongly show a 0% repeat rate. To calculate the real **3.04%** repeat customer rate, all retention logic in both SQL and DAX groups by **`customer_unique_id`**.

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
```

---

## Tools Used

- **PostgreSQL** — data storage, auditing, cleaning views, and exploratory SQL
- **Python** — loading raw CSV data into PostgreSQL
- **Power BI Desktop & DAX** — data modeling, KPI measures, and interactive dashboards
- **VS Code & Git/GitHub** — version control and documentation

---

## How to Run It Yourself

1. **Clone the repository:**
   ```bash
   git clone https://github.com/Wasim-Ahmad-0/olist-ecommerce-analytics.git
   cd olist-ecommerce-analytics
   ```
2. **Download the dataset:**
   Grab the 9 CSV files from the [Olist Brazilian E-Commerce Dataset on Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and place them in `data/raw/`.
3. **Set up Python & PostgreSQL:**
   - Install Python packages: `pip install pandas sqlalchemy psycopg2-binary python-dotenv`
   - Create a PostgreSQL database (e.g., `olist_db`) and add your credentials to a `.env` file.
   - Run `python scripts/load_olist_to_postgres.py` to load all 9 CSVs into PostgreSQL.
4. **Run the SQL scripts in order (`01` → `05`):**
   - `sql/01_create_tables.sql`
   - `sql/02_data_audit.sql`
   - `sql/03_cleaning_views.sql`
   - `sql/04_sales_delivery_analysis.sql`
   - `sql/05_retention_reviews_window.sql`
5. **Open the dashboard:**
   Open `powerbi/olist_sales_delivery.pbix` in Power BI Desktop. *(Data is saved in Import mode inside the `.pbix`, so you can explore it without connecting to a live PostgreSQL server.)*

---

## What I'd Improve Next

- Add a dedicated **new vs. returning customer** cohort trend chart on Page 3.
- Standardize color coding (e.g., highlight late deliveries in muted red and on-time in blue) and add subtle card borders for an even cleaner look.
- Explore seller-level delay patterns to see whether specific sellers or shipping routes drive the worst state-level late rates.