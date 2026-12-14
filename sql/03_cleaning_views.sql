-- ============================================================================
-- 1. CLEAN ORDERS VIEW
-- Fixes: Flags valid deliveries, filters out illogical "time-travel" dates,
--        and pre-calculates delivery speed & lateness metrics.
-- ============================================================================
CREATE OR REPLACE VIEW vw_orders_clean AS
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    -- Flag whether the order has a valid, chronologically sound delivery timestamp
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_delivered_customer_date >= o.order_purchase_timestamp
        THEN TRUE
        ELSE FALSE
    END AS is_valid_delivery,
    -- Actual delivery time in days (rounded to 1 decimal)
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date >= o.order_purchase_timestamp
        THEN ROUND(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0, 1)
    END AS actual_delivery_days,
    -- Positive = late, Negative = delivered early
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date >= o.order_purchase_timestamp
        THEN ROUND(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_estimated_delivery_date)) / 86400.0, 1)
    END AS days_vs_estimated,
    -- Clean binary flag for late deliveries
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN TRUE
        ELSE FALSE
    END AS is_late_delivery
FROM olist_orders o
JOIN olist_customers c
    ON o.customer_id = c.customer_id;


-- ============================================================================
-- 2. ENRICHED ORDER ITEMS VIEW
-- Fixes: Joins English category names, translates the 2 missing Portuguese
--        categories, labels NULL categories as 'uncategorized', and calculates
--        total item revenue (price + freight).
-- ============================================================================
CREATE OR REPLACE VIEW vw_order_items_clean AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    oi.shipping_limit_date,
    COALESCE(
        t.product_category_name_english,
        CASE p.product_category_name
            WHEN 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'kitchen_portable_appliances'
            WHEN 'pc_gamer' THEN 'pc_gamer'
            ELSE NULL
        END,
        'uncategorized'
    ) AS category_english,
    oi.price,
    oi.freight_value,
    (oi.price + oi.freight_value) AS total_item_value
FROM olist_order_items oi
LEFT JOIN olist_products p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
LEFT JOIN olist_sellers s
    ON oi.seller_id = s.seller_id;


-- ============================================================================
-- 3. ORDER-LEVEL PAYMENTS VIEW (Prevents Fan-Out Double Counting)
-- Fixes: Aggregates multiple payment rows into 1 row per order_id.
-- ============================================================================
CREATE OR REPLACE VIEW vw_order_payments_clean AS
SELECT
    order_id,
    COUNT(*) AS payment_count,
    MAX(payment_installments) AS max_installments,
    STRING_AGG(DISTINCT payment_type, ', ' ORDER BY payment_type) AS payment_methods,
    SUM(payment_value) AS total_payment_value
FROM olist_order_payments
GROUP BY order_id;


-- ============================================================================
-- 4. ORDER-LEVEL REVIEWS VIEW (1 Review Per Order)
-- Fixes: Deduplicates orders that received more than one review entry.
-- ============================================================================
CREATE OR REPLACE VIEW vw_order_reviews_clean AS
SELECT DISTINCT ON (order_id)
    order_id,
    review_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp
FROM olist_order_reviews
ORDER BY order_id, review_creation_date DESC;


-- ============================================================================
-- 5. DEDUPLICATED GEOLOCATION VIEW (1 Coordinate Pair Per Zip Prefix)
-- Fixes: Collapses 1,000,163 raw GPS pings into ~19,015 unique zip prefixes
--        using median coordinates so map joins never multiply rows.
-- ============================================================================
CREATE OR REPLACE VIEW vw_geolocation_clean AS
SELECT
    geolocation_zip_code_prefix AS zip_code_prefix,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY geolocation_lat) AS lat,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY geolocation_lng) AS lng,
    MAX(geolocation_city) AS city,
    MAX(geolocation_state) AS state
FROM olist_geolocation
GROUP BY geolocation_zip_code_prefix;