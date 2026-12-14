-- ============================================================================
-- QUERY 1: Monthly Revenue (GMV), Order Volume, and Average Order Value (AOV)
-- ============================================================================
WITH monthly_orders AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS order_month,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(p.total_payment_value), 2) AS total_gmv,
        ROUND(AVG(p.total_payment_value), 2) AS avg_order_value
    FROM vw_orders_clean o
    JOIN vw_order_payments_clean p
        ON o.order_id = p.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY 1
)
SELECT
    order_month,
    total_orders,
    total_gmv,
    avg_order_value,
    ROUND(
        100.0 * (total_gmv - LAG(total_gmv) OVER (ORDER BY order_month))
        / NULLIF(LAG(total_gmv) OVER (ORDER BY order_month), 0),
        1
    ) AS mom_gmv_growth_pct
FROM monthly_orders
ORDER BY order_month;


-- ============================================================================
-- QUERY 2: Top 15 Product Categories by Revenue & Freight Share
-- ============================================================================
WITH category_sales AS (
    SELECT
        i.category_english,
        COUNT(DISTINCT i.order_id) AS orders,
        COUNT(*) AS units_sold,
        ROUND(SUM(i.price), 2) AS product_revenue,
        ROUND(SUM(i.freight_value), 2) AS total_freight,
        ROUND(SUM(i.total_item_value), 2) AS gross_revenue
    FROM vw_order_items_clean i
    JOIN vw_orders_clean o
        ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY 1
)
SELECT
    category_english,
    orders,
    units_sold,
    product_revenue,
    total_freight,
    ROUND(100.0 * total_freight / NULLIF(gross_revenue, 0), 1) AS freight_share_pct,
    ROUND(100.0 * gross_revenue / SUM(gross_revenue) OVER (), 2) AS revenue_share_pct
FROM category_sales
ORDER BY gross_revenue DESC
LIMIT 15;


-- ============================================================================
-- QUERY 3: Delivery Speed & Late Delivery Rate by Customer State
-- (Filtered to states with at least 500 delivered orders for statistical reliability)
-- ============================================================================
SELECT
    customer_state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(AVG(days_vs_estimated), 1) AS avg_days_vs_estimated,
    COUNT(*) FILTER (WHERE is_late_delivery) AS late_orders,
    ROUND(100.0 * COUNT(*) FILTER (WHERE is_late_delivery) / COUNT(*), 2) AS late_delivery_pct
FROM vw_orders_clean
WHERE is_valid_delivery = TRUE
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY late_delivery_pct DESC;


-- ============================================================================
-- QUERY 4: Seller-to-Customer Route Bottlenecks (Top 10 Slowest State Pairs)
-- ============================================================================
WITH order_routes AS (
    SELECT DISTINCT
        o.order_id,
        i.seller_state,
        o.customer_state,
        o.actual_delivery_days,
        o.is_late_delivery
    FROM vw_orders_clean o
    JOIN vw_order_items_clean i
        ON o.order_id = i.order_id
    WHERE o.is_valid_delivery = TRUE
)
SELECT
    seller_state || ' -> ' || customer_state AS shipping_route,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(actual_delivery_days), 1) AS avg_delivery_days,
    ROUND(100.0 * COUNT(*) FILTER (WHERE is_late_delivery) / COUNT(*), 2) AS late_delivery_pct
FROM order_routes
GROUP BY 1
HAVING COUNT(*) >= 300
ORDER BY late_delivery_pct DESC
LIMIT 10;


-- ============================================================================
-- QUERY 5: Payment Method Breakdown & Installment Behavior
-- ============================================================================
SELECT
    payment_type,
    COUNT(DISTINCT order_id) AS orders,
    ROUND(AVG(payment_installments), 1) AS avg_installments,
    ROUND(AVG(payment_value), 2) AS avg_payment_value,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(100.0 * SUM(payment_value) / SUM(SUM(payment_value)) OVER (), 2) AS share_of_gmv_pct
FROM olist_order_payments
WHERE payment_type <> 'not_defined'
GROUP BY payment_type
ORDER BY total_payment_value DESC;