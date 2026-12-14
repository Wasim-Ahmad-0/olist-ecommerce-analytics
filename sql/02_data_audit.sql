-- 1. Order status distribution & missing delivery dates
SELECT 
    order_status,
    COUNT(*) AS total_orders,
    COUNT(order_approved_at) AS has_approved_date,
    COUNT(order_delivered_carrier_date) AS has_carrier_date,
    COUNT(order_delivered_customer_date) AS has_delivered_date
FROM olist_orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- 2. Illogical timestamps (delivered before purchased, or delivered before shipped)
SELECT 
    COUNT(*) FILTER (WHERE order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase,
    COUNT(*) FILTER (WHERE order_delivered_customer_date < order_delivered_carrier_date) AS delivered_before_carrier,
    COUNT(*) FILTER (WHERE order_approved_at < order_purchase_timestamp) AS approved_before_purchase
FROM olist_orders;

-- 3. Products with NULL categories or missing English translations
SELECT 
    p.product_category_name AS portuguese_name,
    t.product_category_name_english AS english_name,
    COUNT(*) AS product_count
FROM olist_products p
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NULL 
   OR t.product_category_name_english IS NULL
GROUP BY 1, 2
ORDER BY product_count DESC;

-- 4. Price & freight anomalies
SELECT 
    COUNT(*) AS total_items,
    COUNT(*) FILTER (WHERE price <= 0) AS zero_or_negative_price,
    COUNT(*) FILTER (WHERE freight_value < 0) AS negative_freight,
    COUNT(*) FILTER (WHERE freight_value = 0) AS free_shipping_items,
    MIN(price) AS min_price,
    MAX(price) AS max_price
FROM olist_order_items;

-- 5. Geolocation fan-out check (1M+ rows vs unique zip prefixes)
SELECT 
    COUNT(*) AS total_geo_rows,
    COUNT(DISTINCT geolocation_zip_code_prefix) AS unique_zip_prefixes
FROM olist_geolocation;

-- 6. Multi-item & multi-payment orders (the #1 cause of SQL double-counting)
SELECT 
    (SELECT COUNT(*) FROM olist_orders) AS total_orders,
    (SELECT COUNT(DISTINCT order_id) FROM olist_order_items) AS orders_with_items,
    (SELECT COUNT(*) FROM olist_order_items) AS total_item_rows,
    (SELECT COUNT(*) FROM olist_order_payments) AS total_payment_rows;