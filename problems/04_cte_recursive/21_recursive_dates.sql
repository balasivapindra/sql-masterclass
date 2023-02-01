-- ============================================
-- Problem 21: Recursive CTEs - Date Generation
-- Difficulty: Hard
-- Topics: Recursive date series, filling gaps, calendar tables
-- ============================================

-- PROBLEM 21a:
-- Generate a complete calendar of dates and fill in daily revenue,
-- showing $0 for days with no orders. This eliminates gaps in time series.

-- SCHEMA REFERENCE:
-- orders(order_id, order_date, total_amount, status, ...)

-- HINT:
-- Use a recursive CTE to generate all dates in a range, then LEFT JOIN to orders.
-- Alternative: generate_series function (PostgreSQL-specific).

-- SOLUTION:
-- Method 1: Recursive CTE (works in most SQL databases)
WITH RECURSIVE date_range AS (
    SELECT MIN(order_date::date) AS dt
    FROM orders

    UNION ALL

    SELECT dt + 1
    FROM date_range
    WHERE dt < (SELECT MAX(order_date::date) FROM orders)
),
daily_revenue AS (
    SELECT
        order_date::date AS day,
        COUNT(*) AS order_count,
        SUM(total_amount) AS revenue
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY order_date::date
)
SELECT
    dr.dt AS date,
    EXTRACT(DOW FROM dr.dt) AS day_of_week,
    TO_CHAR(dr.dt, 'Day') AS day_name,
    COALESCE(d.order_count, 0) AS orders,
    COALESCE(d.revenue, 0) AS revenue,
    SUM(COALESCE(d.revenue, 0)) OVER (ORDER BY dr.dt) AS cumulative_revenue,
    AVG(COALESCE(d.revenue, 0)) OVER (
        ORDER BY dr.dt
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS rolling_7d_avg
FROM date_range dr
LEFT JOIN daily_revenue d ON dr.dt = d.day
ORDER BY dr.dt;

-- Method 2: generate_series (PostgreSQL-specific, preferred)
-- SELECT
--     d::date AS date,
--     COALESCE(SUM(o.total_amount), 0) AS revenue
-- FROM generate_series(
--     (SELECT MIN(order_date)::date FROM orders),
--     (SELECT MAX(order_date)::date FROM orders),
--     '1 day'::interval
-- ) d
-- LEFT JOIN orders o ON o.order_date::date = d::date
-- GROUP BY d::date
-- ORDER BY d::date;

-- EXPLANATION:
-- The recursive CTE generates one row per date: start, start+1, start+2, ...
-- until it reaches the max date. This creates a continuous calendar.
-- LEFT JOIN to orders ensures every date appears, even with 0 orders.
-- Without gap-filling, time series charts would have misleading jumps.
-- generate_series is simpler but PostgreSQL-specific.


-- ============================================

-- PROBLEM 21b:
-- Generate a monthly summary with month-over-month comparisons,
-- even for months with zero activity.

-- HINT:
-- Generate all months, then LEFT JOIN to aggregated order data.

-- SOLUTION:
WITH RECURSIVE months AS (
    SELECT DATE_TRUNC('month', MIN(order_date))::date AS month
    FROM orders

    UNION ALL

    SELECT (month + INTERVAL '1 month')::date
    FROM months
    WHERE month < (SELECT DATE_TRUNC('month', MAX(order_date))::date FROM orders)
),
monthly_data AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        COUNT(*) AS orders,
        COUNT(DISTINCT customer_id) AS unique_customers,
        SUM(total_amount) AS revenue,
        AVG(total_amount) AS aov
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    m.month,
    TO_CHAR(m.month, 'YYYY-MM') AS year_month,
    COALESCE(md.orders, 0) AS orders,
    COALESCE(md.unique_customers, 0) AS unique_customers,
    COALESCE(ROUND(md.revenue, 2), 0) AS revenue,
    COALESCE(ROUND(md.aov, 2), 0) AS aov,
    LAG(md.revenue) OVER (ORDER BY m.month) AS prev_month_revenue,
    ROUND(
        (COALESCE(md.revenue, 0) - LAG(COALESCE(md.revenue, 0)) OVER (ORDER BY m.month))
        / NULLIF(LAG(COALESCE(md.revenue, 0)) OVER (ORDER BY m.month), 0) * 100
    , 1) AS mom_growth_pct
FROM months m
LEFT JOIN monthly_data md ON m.month = md.month
ORDER BY m.month;

-- EXPLANATION:
-- Recursive CTE generates every month from first to last order.
-- LEFT JOIN fills in actual data; COALESCE replaces NULL with 0.
-- LAG works on the gap-filled series, giving correct MoM comparisons.
-- Without gap-filling, a month with no orders would be invisible,
-- and the MoM calculation would compare to the wrong prior month.


-- ============================================

-- PROBLEM 21c:
-- Generate a business hours breakdown: for each day in the last month,
-- create rows for each business hour (9 AM to 5 PM) and show order volume.

-- HINT:
-- Nest two recursive CTEs: one for dates, one for hours.
-- Or use a single recursive CTE with date+hour combination.

-- SOLUTION:
WITH RECURSIVE business_hours AS (
    -- Generate date + hour combinations for the last 30 days
    SELECT
        CURRENT_DATE - 30 AS dt,
        9 AS hour_of_day  -- start at 9 AM

    UNION ALL

    SELECT
        CASE WHEN hour_of_day = 17 THEN dt + 1 ELSE dt END,
        CASE WHEN hour_of_day = 17 THEN 9 ELSE hour_of_day + 1 END
    FROM business_hours
    WHERE dt + CASE WHEN hour_of_day = 17 THEN 1 ELSE 0 END <= CURRENT_DATE
),
hourly_orders AS (
    SELECT
        order_date::date AS order_day,
        EXTRACT(HOUR FROM order_date)::int AS order_hour,
        COUNT(*) AS order_count,
        SUM(total_amount) AS revenue
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
      AND EXTRACT(HOUR FROM order_date) BETWEEN 9 AND 17
    GROUP BY order_date::date, EXTRACT(HOUR FROM order_date)
)
SELECT
    bh.dt AS date,
    bh.hour_of_day || ':00' AS hour,
    TO_CHAR(bh.dt, 'Day') AS day_name,
    COALESCE(ho.order_count, 0) AS orders,
    COALESCE(ROUND(ho.revenue, 2), 0) AS revenue
FROM business_hours bh
LEFT JOIN hourly_orders ho ON bh.dt = ho.order_day AND bh.hour_of_day = ho.order_hour
WHERE EXTRACT(DOW FROM bh.dt) BETWEEN 1 AND 5  -- weekdays only
ORDER BY bh.dt, bh.hour_of_day;

-- EXPLANATION:
-- This recursive CTE generates a grid of (date, hour) combinations.
-- When hour reaches 17 (5 PM), it resets to 9 and advances the date.
-- The weekday filter (DOW 1-5) excludes weekends.
-- This creates the skeleton for a heatmap visualization of order activity.
-- In production, you might use generate_series for both dimensions.
