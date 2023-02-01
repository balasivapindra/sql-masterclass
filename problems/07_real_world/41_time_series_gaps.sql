-- ============================================
-- Problem 41: Time Series Gap Detection
-- Difficulty: Hard
-- Topics: Gap detection, missing data, time series completeness
-- ============================================

-- PROBLEM:
-- Identify gaps in time series data: missing dates in daily revenue,
-- periods of no activity per customer, and data quality issues.

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- Generate a complete date series, then LEFT JOIN actual data.
-- Days with NULL = gaps.

-- SOLUTION:

-- Part 1: Find missing dates in the order stream
WITH date_range AS (
    SELECT generate_series(
        (SELECT MIN(order_date)::date FROM orders),
        (SELECT MAX(order_date)::date FROM orders),
        '1 day'::interval
    )::date AS dt
),
daily_orders AS (
    SELECT order_date::date AS day, COUNT(*) AS orders
    FROM orders
    GROUP BY order_date::date
),
gaps AS (
    SELECT
        dr.dt,
        EXTRACT(DOW FROM dr.dt) AS day_of_week,
        TO_CHAR(dr.dt, 'Day') AS day_name,
        do.orders,
        CASE WHEN do.orders IS NULL THEN 1 ELSE 0 END AS is_gap,
        -- Find consecutive gaps
        SUM(CASE WHEN do.orders IS NULL THEN 0 ELSE 1 END) OVER (ORDER BY dr.dt) AS gap_group
    FROM date_range dr
    LEFT JOIN daily_orders do ON dr.dt = do.day
)
SELECT
    MIN(dt) AS gap_start,
    MAX(dt) AS gap_end,
    COUNT(*) AS gap_days,
    STRING_AGG(DISTINCT day_name, ', ') AS days_of_week
FROM gaps
WHERE is_gap = 1
GROUP BY gap_group
HAVING COUNT(*) >= 2  -- gaps of 2+ consecutive days
ORDER BY gap_start;

-- Part 2: Customer inactivity periods
WITH customer_orders AS (
    SELECT
        customer_id,
        order_date::date AS order_day,
        LEAD(order_date::date) OVER (PARTITION BY customer_id ORDER BY order_date) AS next_order_day
    FROM orders
    WHERE status NOT IN ('cancelled')
),
inactivity AS (
    SELECT
        c.first_name || ' ' || c.last_name AS customer,
        co.order_day AS last_active,
        co.next_order_day AS returned_on,
        co.next_order_day - co.order_day AS gap_days
    FROM customer_orders co
    INNER JOIN customers c ON co.customer_id = c.customer_id
    WHERE co.next_order_day IS NOT NULL
)
SELECT *
FROM inactivity
WHERE gap_days > 90  -- gaps longer than 3 months
ORDER BY gap_days DESC
LIMIT 20;

-- EXPLANATION:
-- generate_series creates a complete date sequence (no gaps).
-- LEFT JOIN reveals days with no orders (NULL).
-- The "gap group" technique uses a running sum that increments on non-gap days,
-- creating a constant value for consecutive gap days.
-- Grouping by gap_group gives us the start/end of each gap period.
-- Customer inactivity uses LEAD to find the next order date per customer.
-- This is essential for monitoring data pipelines and user engagement.
