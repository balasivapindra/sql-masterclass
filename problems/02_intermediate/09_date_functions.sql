-- ============================================
-- Problem 9: Date Functions
-- Difficulty: Medium
-- Topics: DATE_TRUNC, EXTRACT, INTERVAL, AGE, date arithmetic
-- ============================================

-- PROBLEM 9a:
-- Calculate employee tenure in years, months, and days.
-- Classify tenure: 'New' (< 1 year), 'Developing' (1-2 years),
-- 'Established' (2-4 years), 'Veteran' (4+ years).

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, hire_date, salary, department_id, ...)

-- HINT:
-- Use AGE() to compute the difference between now and hire_date.
-- EXTRACT parts from the AGE interval.

-- SOLUTION:
SELECT
    e.first_name || ' ' || e.last_name AS employee,
    e.hire_date,
    AGE(CURRENT_DATE, e.hire_date) AS tenure,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, e.hire_date)) AS years,
    EXTRACT(MONTH FROM AGE(CURRENT_DATE, e.hire_date)) AS months,
    CASE
        WHEN AGE(CURRENT_DATE, e.hire_date) < INTERVAL '1 year'  THEN 'New'
        WHEN AGE(CURRENT_DATE, e.hire_date) < INTERVAL '2 years' THEN 'Developing'
        WHEN AGE(CURRENT_DATE, e.hire_date) < INTERVAL '4 years' THEN 'Established'
        ELSE 'Veteran'
    END AS tenure_category,
    d.name AS department
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
ORDER BY e.hire_date;

-- EXPLANATION:
-- AGE(end, start) returns an INTERVAL like '3 years 2 mons 15 days'.
-- EXTRACT pulls specific components from the interval.
-- INTERVAL literals can be compared with < and > operators.
-- CURRENT_DATE returns today's date (no time component).


-- ============================================

-- PROBLEM 9b:
-- Analyze order patterns by day of week and hour of day.
-- Which day/hour combinations have the highest order volume?

-- HINT:
-- EXTRACT(DOW FROM ...) gives 0=Sunday through 6=Saturday.
-- EXTRACT(HOUR FROM ...) gives the hour (0-23).

-- SOLUTION:
SELECT
    CASE EXTRACT(DOW FROM order_date)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
    END AS day_of_week,
    EXTRACT(HOUR FROM order_date)::int AS hour_of_day,
    COUNT(*) AS order_count,
    ROUND(AVG(total_amount), 2) AS avg_order_value,
    SUM(total_amount) AS total_revenue
FROM orders
WHERE status NOT IN ('cancelled', 'returned')
GROUP BY EXTRACT(DOW FROM order_date), EXTRACT(HOUR FROM order_date)
ORDER BY order_count DESC
LIMIT 15;

-- EXPLANATION:
-- DOW = Day Of Week. This analysis helps businesses staff appropriately
-- and time their marketing campaigns. The simple CASE translates numbers
-- to readable day names. Real analytics dashboards often include this
-- type of temporal analysis.


-- ============================================

-- PROBLEM 9c:
-- Find the gap in days between consecutive orders for each customer.
-- Identify customers with increasing gaps (potential churn risk).

-- HINT:
-- Use LAG() window function to get the previous order date,
-- then compute the difference.

-- SOLUTION:
WITH order_gaps AS (
    SELECT
        customer_id,
        order_date,
        LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS prev_order_date,
        order_date - LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS gap_interval,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) AS order_num
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
),
gap_trends AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders,
        AVG(EXTRACT(EPOCH FROM gap_interval) / 86400)::int AS avg_gap_days,
        -- Compare avg gap in recent half vs first half
        AVG(CASE WHEN order_num > total_orders / 2
            THEN EXTRACT(EPOCH FROM gap_interval) / 86400 END)::int AS recent_avg_gap,
        AVG(CASE WHEN order_num <= total_orders / 2
            THEN EXTRACT(EPOCH FROM gap_interval) / 86400 END)::int AS early_avg_gap
    FROM order_gaps
    CROSS JOIN LATERAL (
        SELECT COUNT(*) AS total_orders
        FROM order_gaps og2
        WHERE og2.customer_id = order_gaps.customer_id
    ) counts
    WHERE prev_order_date IS NOT NULL
    GROUP BY customer_id
    HAVING COUNT(*) >= 3
)
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    gt.total_orders,
    gt.avg_gap_days,
    gt.early_avg_gap,
    gt.recent_avg_gap,
    CASE
        WHEN gt.recent_avg_gap > gt.early_avg_gap * 1.5 THEN 'High Churn Risk'
        WHEN gt.recent_avg_gap > gt.early_avg_gap        THEN 'Moderate Risk'
        ELSE 'Healthy'
    END AS churn_risk
FROM gap_trends gt
INNER JOIN customers c ON gt.customer_id = c.customer_id
ORDER BY gt.recent_avg_gap DESC NULLS LAST
LIMIT 20;

-- EXPLANATION:
-- LAG() is a window function that accesses the previous row's value.
-- We compare average gap in recent orders vs early orders.
-- If recent gaps are 1.5x+ larger, the customer is buying less frequently.
-- This is a core retention/churn analysis technique used at most e-commerce companies.
