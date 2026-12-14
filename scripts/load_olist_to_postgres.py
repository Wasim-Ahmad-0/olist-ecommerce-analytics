import os
from pathlib import Path
import psycopg2
from dotenv import load_dotenv

load_dotenv()

DATA_DIR = Path("data/raw")

# Loaded in parent -> child order so foreign keys are satisfied
TABLES_TO_LOAD = [
    ("product_category_name_translation", "product_category_name_translation.csv"),
    ("olist_customers", "olist_customers_dataset.csv"),
    ("olist_sellers", "olist_sellers_dataset.csv"),
    ("olist_products", "olist_products_dataset.csv"),
    ("olist_orders", "olist_orders_dataset.csv"),
    ("olist_order_items", "olist_order_items_dataset.csv"),
    ("olist_order_payments", "olist_order_payments_dataset.csv"),
    ("olist_order_reviews", "olist_order_reviews_dataset.csv"),
    ("olist_geolocation", "olist_geolocation_dataset.csv"),
]

def main():
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "olist_db"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
    )
    conn.autocommit = False

    try:
        with conn.cursor() as cur:
            for table_name, csv_file in TABLES_TO_LOAD:
                csv_path = DATA_DIR / csv_file
                print(f"Loading {csv_file} -> {table_name} ...")

                # Truncate first so re-running the script never duplicates rows
                cur.execute(f"TRUNCATE TABLE {table_name} CASCADE;")

                with open(csv_path, "r", encoding="utf-8-sig") as f:
                    cur.copy_expert(
                        f"COPY {table_name} FROM STDIN WITH (FORMAT CSV, HEADER TRUE)",
                        f,
                    )

                cur.execute(f"SELECT COUNT(*) FROM {table_name};")
                count = cur.fetchone()[0]
                print(f"  ✓ Loaded {count:,} rows")

        conn.commit()
        print("\nAll 9 tables loaded successfully!")
    except Exception as e:
        conn.rollback()
        print(f"\nError occurred, rolled back changes: {e}")
    finally:
        conn.close()

if __name__ == "__main__":
    main()