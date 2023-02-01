-- ============================================
-- Problem 29: Materialized Views
-- Difficulty: Hard
-- Topics: CREATE MATERIALIZED VIEW, REFRESH, indexing, staleness
-- ============================================

-- PROBLEM 29a:
-- Create a materialized view for a product performance dashboard
-- that pre-computes expensive aggregations.

-- SCHEMA REFERENCE:
-- products, order_items, orders, categories

-- HINT:
-- Materialized views store query results physically. They must be
-- refreshed to reflect new data.

-- SOLUTION:

-- Create the materialized view
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_product_performance AS
SELECT
    p.product_id,
    p.name AS product_name,
    cat.name AS category,
    p.price AS current_price,
    p.cost AS unit_cost,
    p.stock_quantity,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COALESCE(SUM(oi.quantity), 0) AS total_units_sold,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS gross_revenue,
    COALESCE(SUM(oi.quantity * p.cost), 0) AS total_cogs,
    COALESCE(SUM(oi.quantity * oi.unit_price) - SUM(oi.quantity * p.cost), 0) AS gross_profit,
    CASE
        WHEN SUM(oi.quantity * oi.unit_price) > 0
        THEN ROUND(
            (SUM(oi.quantity * oi.unit_price) - SUM(oi.quantity * p.cost))
            / SUM(oi.quantity * oi.unit_price) * 100, 1
        )
        ELSE 0
    END AS gross_margin_pct,
    MIN(o.order_date)::date AS first_sale_date,
    MAX(o.order_date)::date AS last_sale_date,
    COALESCE(ROUND(AVG(oi.quantity * oi.unit_price), 2), 0) AS avg_revenue_per_order,
    NOW() AS refreshed_at
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.status = 'delivered'
GROUP BY p.product_id, p.name, cat.name, p.price, p.cost, p.stock_quantity
WITH NO DATA;  -- create structure without populating

-- Add indexes for common query patterns
CREATE UNIQUE INDEX idx_mv_product_perf_id ON mv_product_performance (product_id);
CREATE INDEX idx_mv_product_perf_category ON mv_product_performance (category);
CREATE INDEX idx_mv_product_perf_revenue ON mv_product_performance (gross_revenue DESC);

-- Populate the materialized view
REFRESH MATERIALIZED VIEW mv_product_performance;

-- Query it (much faster than the underlying joins)
SELECT
    product_name,
    category,
    total_units_sold,
    gross_revenue,
    gross_profit,
    gross_margin_pct,
    stock_quantity,
    CASE
        WHEN total_units_sold > 0
        THEN ROUND(stock_quantity::numeric /
             (total_units_sold::numeric / NULLIF(
                 EXTRACT(DAY FROM (last_sale_date - first_sale_date)), 0
             )), 0)
        ELSE NULL
    END AS estimated_days_of_stock,
    refreshed_at
FROM mv_product_performance
ORDER BY gross_revenue DESC;

-- EXPLANATION:
-- CREATE MATERIALIZED VIEW stores the query result as a physical table.
-- WITH NO DATA creates the structure without running the query.
-- REFRESH MATERIALIZED VIEW re-runs the query and updates stored data.
-- REFRESH MATERIALIZED VIEW CONCURRENTLY: allows reads during refresh
--   (requires a UNIQUE index on the view).
-- Unlike regular views (which re-run the query each time), materialized views
-- return pre-computed results instantly.
-- Trade-off: data can be stale between refreshes.


-- ============================================

-- PROBLEM 29b:
-- Create a materialized view for customer segments that refreshes
-- incrementally using a timestamp-based approach.

-- HINT:
-- Track the last refresh time to only process new/changed records.

-- SOLUTION:

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_customer_segments AS
WITH customer_metrics AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.email,
        c.state,
        c.signup_date,
        COUNT(o.order_id) AS order_count,
        COALESCE(SUM(o.total_amount), 0) AS total_spent,
        MAX(o.order_date) AS last_order_date,
        EXTRACT(DAY FROM NOW() - MAX(o.order_date)) AS days_since_last_order
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.state, c.signup_date
)
SELECT
    *,
    -- RFM Segments
    CASE
        WHEN order_count = 0 THEN 'Never Purchased'
        WHEN days_since_last_order <= 30 AND total_spent > 1000 THEN 'VIP Active'
        WHEN days_since_last_order <= 30 THEN 'Active'
        WHEN days_since_last_order <= 90 THEN 'At Risk'
        WHEN days_since_last_order <= 180 THEN 'Lapsing'
        ELSE 'Churned'
    END AS segment,
    NTILE(5) OVER (ORDER BY total_spent DESC) AS spending_quintile,
    NOW() AS computed_at
FROM customer_metrics;

CREATE UNIQUE INDEX IF NOT EXISTS idx_mv_cust_seg_id ON mv_customer_segments (customer_id);
CREATE INDEX IF NOT EXISTS idx_mv_cust_seg_segment ON mv_customer_segments (segment);

-- Refresh (use CONCURRENTLY in production for zero-downtime)
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_customer_segments;

-- Usage: segment distribution
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(total_spent), 2) AS avg_spent,
    ROUND(AVG(order_count), 1) AS avg_orders,
    ROUND(AVG(days_since_last_order), 0) AS avg_days_inactive
FROM mv_customer_segments
GROUP BY segment
ORDER BY avg_spent DESC;

-- EXPLANATION:
-- This materialized view pre-computes customer segments for fast dashboard queries.
-- REFRESH CONCURRENTLY:
--   Pros: Doesn't lock the view (reads continue during refresh).
--   Cons: Requires a UNIQUE index, uses more temp space, slightly slower refresh.
-- Typical refresh cadence: hourly for dashboards, daily for reports.
-- In production, schedule refreshes via pg_cron or external scheduler.


-- ============================================

-- Cleanup (optional -- remove views when done practicing)
-- DROP MATERIALIZED VIEW IF EXISTS mv_product_performance;
-- DROP MATERIALIZED VIEW IF EXISTS mv_customer_segments;
