-- ============================================================================
-- QUERY 1: True Repeat-Purchase Rate (Using ROW_NUMBER on customer_unique_id)
-- Remember: Olist generates a new customer_id per order, so we MUST group by
-- customer_unique_id to spot returning shoppers.
-- ============================================================================
WITH customer_order_sequence AS (
    SELECT
        customer_unique_id,
        order_id,
        order_purchase_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp
        ) AS order_number
    FROM vw_orders_clean
    WHERE order_status NOT IN ('canceled', 'unavailable')
),
customer_summary AS (
    SELECT
        customer_unique_id,
        MAX(order_number) AS total_orders_placed
    FROM customer_order_sequence
    GROUP BY customer_unique_id
)
SELECT
    CASE
        WHEN total_orders_placed = 1 THEN '1 Order (One-Time)'
        WHEN total_orders_placed = 2 THEN '2 Orders (Repeat)'
        ELSE '3+ Orders (Loyal)'
    END AS customer_segment,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM customer_summary
GROUP BY 1
ORDER BY customer_count DESC;


-- ============================================================================
-- QUERY 2: Days Between 1st and 2nd Order (Using LAG)
-- Helps marketing know the ideal window to send a re-engagement coupon.
-- ============================================================================
WITH ordered_purchases AS (
    SELECT
        customer_unique_id,
        order_id,
        order_purchase_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp
        ) AS order_num,
        LAG(order_purchase_timestamp) OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp
        ) AS previous_order_timestamp
    FROM vw_orders_clean
    WHERE order_status NOT IN ('canceled', 'unavailable')
)
SELECT
    COUNT(*) AS second_orders_count,
    ROUND(AVG(EXTRACT(EPOCH FROM (order_purchase_timestamp - previous_order_timestamp)) / 86400.0), 1) AS avg_days_to_second_order,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_purchase_timestamp - previous_order_timestamp)) / 86400.0
    )::NUMERIC(10,1) AS median_days_to_second_order
FROM ordered_purchases
WHERE order_num = 2;


-- ============================================================================
-- QUERY 3: How Delivery Delays Crush Review Scores (Core Late-Delivery Finding)
-- Buckets every delivered order by earliness/lateness and compares star ratings.
-- ============================================================================
WITH delivery_reviews AS (
    SELECT
        o.order_id,
        o.days_vs_estimated,
        r.review_score,
        CASE
            WHEN o.days_vs_estimated <= -7 THEN '1. Early (7+ days early)'
            WHEN o.days_vs_estimated < 0   THEN '2. Slightly Early (1-6 days)'
            WHEN o.days_vs_estimated = 0   THEN '3. Exact Estimated Day'
            WHEN o.days_vs_estimated <= 3  THEN '4. Slightly Late (1-3 days)'
            WHEN o.days_vs_estimated <= 7  THEN '5. Moderately Late (4-7 days)'
            ELSE                                '6. Severely Late (8+ days)'
        END AS delivery_timeliness_bucket
    FROM vw_orders_clean o
    JOIN vw_order_reviews_clean r
        ON o.order_id = r.order_id
    WHERE o.is_valid_delivery = TRUE
)
SELECT
    delivery_timeliness_bucket,
    COUNT(*) AS reviewed_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_of_orders_pct,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 1) / COUNT(*), 1) AS one_star_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 5) / COUNT(*), 1) AS five_star_pct
FROM delivery_reviews
GROUP BY delivery_timeliness_bucket
ORDER BY delivery_timeliness_bucket;


-- ============================================================================
-- QUERY 4: Top 10 Categories Ranked by Late Delivery & 1-Star Impact (DENSE_RANK)
-- Identifies which product categories hurt customer satisfaction the most.
-- ============================================================================
WITH category_performance AS (
    SELECT
        i.category_english,
        COUNT(DISTINCT o.order_id) AS delivered_orders,
        ROUND(100.0 * COUNT(DISTINCT o.order_id) FILTER (WHERE o.is_late_delivery) / COUNT(DISTINCT o.order_id), 2) AS late_pct,
        ROUND(AVG(r.review_score), 2) AS avg_review_score,
        ROUND(100.0 * COUNT(DISTINCT o.order_id) FILTER (WHERE r.review_score = 1) / COUNT(DISTINCT o.order_id), 2) AS one_star_pct
    FROM vw_orders_clean o
    JOIN vw_order_items_clean i
        ON o.order_id = i.order_id
    LEFT JOIN vw_order_reviews_clean r
        ON o.order_id = r.order_id
    WHERE o.is_valid_delivery = TRUE
    GROUP BY i.category_english
    HAVING COUNT(DISTINCT o.order_id) >= 500
)
SELECT
    DENSE_RANK() OVER (ORDER BY late_pct DESC) AS worst_delivery_rank,
    category_english,
    delivered_orders,
    late_pct,
    avg_review_score,
    one_star_pct
FROM category_performance
ORDER BY worst_delivery_rank
LIMIT 10;