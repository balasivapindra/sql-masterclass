-- ============================================
-- Problem 14: Moving Averages
-- Difficulty: Medium
-- Topics: AVG OVER, ROWS BETWEEN, frame specifications, smoothing
-- ============================================

-- PROBLEM 14a:
-- Calculate a 7-day moving average of daily revenue.
-- Compare it to the actual daily revenue to identify anomalies.

-- SCHEMA REFERENCE:
-- orders(order_id, order_date, total_amount, status, ...)

-- HINT:
-- Use AVG() OVER (... ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) for a 7-day window.

-- SOLUTION:
WITH daily_revenue AS (
    SELECT
        order_date::date AS day,
        SUM(total_amount) AS revenue,
        COUNT(*) AS order_count
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY order_date::date
)
SELECT
    day,
    revenue,
    order_count,
    ROUND(AVG(revenue) OVER (
        ORDER BY day
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_7d,
    ROUND(AVG(revenue) OVER (
        ORDER BY day
        ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_30d,
    ROUND(
        revenue / NULLIF(AVG(revenue) OVER (
            ORDER BY day
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ), 0) * 100 - 100, 1
    ) AS pct_vs_7d_avg,
    CASE
        WHEN revenue > AVG(revenue) OVER (
            ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) * 1.5 THEN 'Spike'
        WHEN revenue < AVG(revenue) OVER (
            ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) * 0.5 THEN 'Dip'
        ELSE 'Normal'
    END AS anomaly_flag
FROM daily_revenue
ORDER BY day;

-- EXPLANATION:
-- ROWS BETWEEN 6 PRECEDING AND CURRENT ROW = 7 rows total (current + 6 before).
-- Moving averages smooth out daily volatility, revealing the underlying trend.
-- Comparing actual to moving average helps spot anomalies:
--   Spike: actual > 1.5x the average (could be a promo, viral event, etc.)
--   Dip: actual < 0.5x the average (could be a technical issue, holiday, etc.)
-- 30-day moving average shows the broader trend.


-- ============================================

-- PROBLEM 14b:
-- Calculate a centered moving average (looking both forward and backward)
-- for product sales. This is useful for seasonal decomposition.

-- HINT:
-- Use ROWS BETWEEN N PRECEDING AND N FOLLOWING for a centered window.

-- SOLUTION:
WITH weekly_product_sales AS (
    SELECT
        p.product_id,
        p.name AS product,
        DATE_TRUNC('week', o.order_date)::date AS week,
        SUM(oi.quantity) AS units_sold,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM products p
    INNER JOIN order_items oi ON p.product_id = oi.product_id
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY p.product_id, p.name, DATE_TRUNC('week', o.order_date)
)
SELECT
    product,
    week,
    units_sold,
    revenue,
    -- Trailing average (backward-looking)
    ROUND(AVG(revenue) OVER (
        PARTITION BY product_id
        ORDER BY week
        ROWS BETWEEN 3 PRECEDING AND CURRENT ROW
    ), 2) AS trailing_4wk_avg,
    -- Centered average (backward + forward)
    ROUND(AVG(revenue) OVER (
        PARTITION BY product_id
        ORDER BY week
        ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING
    ), 2) AS centered_5wk_avg,
    -- Deviation from trend
    ROUND(revenue - AVG(revenue) OVER (
        PARTITION BY product_id
        ORDER BY week
        ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING
    ), 2) AS deviation_from_trend
FROM weekly_product_sales
WHERE product_id IN (1, 6, 11)  -- sample products
ORDER BY product, week;

-- EXPLANATION:
-- Trailing average: ROWS BETWEEN 3 PRECEDING AND CURRENT ROW (looks back only).
-- Centered average: ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING (looks both ways).
-- Centered averages are better for identifying trends but can't be used for
-- the most recent data points (no future data to average).
-- The deviation shows how much each week differs from its local trend.


-- ============================================

-- PROBLEM 14c:
-- Compute an exponentially-weighted-style approximation using SQL.
-- Weight recent orders more heavily than older ones.

-- HINT:
-- You can't do true EMA in pure SQL easily, but you can approximate
-- with weighted averages using row positions.

-- SOLUTION:
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        SUM(total_amount) AS revenue,
        ROW_NUMBER() OVER (ORDER BY DATE_TRUNC('month', order_date)) AS month_num
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
),
max_month AS (
    SELECT MAX(month_num) AS total_months FROM monthly_revenue
)
SELECT
    mr.month,
    mr.revenue,
    -- Simple moving average
    ROUND(AVG(mr.revenue) OVER (ORDER BY mr.month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)
        AS sma_3m,
    -- Weighted moving average (recent months get higher weights)
    ROUND(
        SUM(mr.revenue * (mr.month_num::numeric / mm.total_months))
        OVER (ORDER BY mr.month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
        /
        NULLIF(SUM(mr.month_num::numeric / mm.total_months)
        OVER (ORDER BY mr.month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0)
    , 2) AS weighted_avg_3m
FROM monthly_revenue mr
CROSS JOIN max_month mm
ORDER BY mr.month;

-- EXPLANATION:
-- Simple moving average (SMA) weights all periods equally.
-- Weighted moving average (WMA) gives higher weights to more recent periods.
-- The weight is proportional to the month number (later months = higher weight).
-- True EMA requires recursive calculations, which is possible with recursive CTEs
-- but complex. This weighted approach is a practical SQL approximation.
-- In practice, you'd likely compute EMA in application code (Python/pandas).
