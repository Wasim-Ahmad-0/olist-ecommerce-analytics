-- 1. Product Category Translation (Portuguese -> English)
CREATE TABLE IF NOT EXISTS product_category_name_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT
);

-- 2. Customers
CREATE TABLE IF NOT EXISTS olist_customers (
    customer_id              TEXT PRIMARY KEY,
    customer_unique_id       TEXT NOT NULL,
    customer_zip_code_prefix VARCHAR(10),
    customer_city            TEXT,
    customer_state           VARCHAR(5)
);

-- 3. Sellers
CREATE TABLE IF NOT EXISTS olist_sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city            TEXT,
    seller_state           VARCHAR(5)
);

-- 4. Products
CREATE TABLE IF NOT EXISTS olist_products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,
    product_name_length        INTEGER,
    product_description_length INTEGER,
    product_photos_qty         INTEGER,
    product_weight_g           INTEGER,
    product_length_cm          INTEGER,
    product_height_cm          INTEGER,
    product_width_cm           INTEGER
);

-- 5. Orders (Central Hub)
CREATE TABLE IF NOT EXISTS olist_orders (
    order_id                      TEXT PRIMARY KEY,
    customer_id                   TEXT REFERENCES olist_customers(customer_id),
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

-- 6. Order Items
CREATE TABLE IF NOT EXISTS olist_order_items (
    order_id            TEXT REFERENCES olist_orders(order_id),
    order_item_id       INTEGER,
    product_id          TEXT REFERENCES olist_products(product_id),
    seller_id           TEXT REFERENCES olist_sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10, 2),
    freight_value       NUMERIC(10, 2),
    PRIMARY KEY (order_id, order_item_id)
);

-- 7. Order Payments
CREATE TABLE IF NOT EXISTS olist_order_payments (
    order_id             TEXT REFERENCES olist_orders(order_id),
    payment_sequential   INTEGER,
    payment_type         TEXT,
    payment_installments INTEGER,
    payment_value        NUMERIC(10, 2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- 8. Order Reviews
CREATE TABLE IF NOT EXISTS olist_order_reviews (
    review_id               TEXT,
    order_id                TEXT REFERENCES olist_orders(order_id),
    review_score            INTEGER,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    PRIMARY KEY (review_id, order_id)
);

-- 9. Geolocation (Staging table - contains multiple lat/lng points per zip code)
CREATE TABLE IF NOT EXISTS olist_geolocation (
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat             NUMERIC(10, 7),
    geolocation_lng             NUMERIC(10, 7),
    geolocation_city            TEXT,
    geolocation_state           VARCHAR(5)
);