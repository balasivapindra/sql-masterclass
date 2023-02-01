-- ============================================
-- Problem 36: User Retention Analysis
-- Difficulty: Hard
-- Topics: Retention rate, cohort analysis, return rate
-- ============================================

-- PROBLEM:
-- Calculate monthly retention rates: of customers who made their first
-- purchase in month X, what percentage returned in months X+1, X+2, etc.?

-- SCHEMA REFERENCE:
-- customers(customer_id, signup_date, ...)
-- orders(order_id, customer_id, order_date, status, ...)

-- HINT:
-- 1. Find each customer's first order month (their cohort).
-- 2. For each subsequent month, check if they placed another order.
-- 3. Group by cohort and months_since_first to get retention rates.

-- SOLUTION:
WITH first_order AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_date))::date AS cohort_month
    FROM orders
    WHERE status NOT IN ('cancelled')
    GROUP BY customer_id
),
monthly_activity AS (
    SELECT DISTINCT
        o.customer_id,
        DATE_TRUNC('month', o.order_date)::date AS activity_month
    FROM orders o
    WHERE o.status NOT IN ('cancelled')
),
retention_data AS (
    SELECT
        fo.cohort_month,
        ma.activity_month,
        EXTRACT(YEAR FROM AGE(ma.activity_month, fo.cohort_month)) * 12 +
        EXTRACT(MONTH FROM AGE(ma.activity_month, fo.cohort_month)) AS months_since_first,
        COUNT(DISTINCT fo.customer_id) AS active_customers
    FROM first_order fo
    INNER JOIN monthly_activity ma ON fo.customer_id = ma.customer_id
    GROUP BY fo.cohort_month, ma.activity_month
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(*) AS cohort_size
    FROM first_order
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(rd.cohort_month, 'YYYY-MM') AS cohort,
    cs.cohort_size,
    rd.months_since_first AS month_n,
    rd.active_customers,
    ROUND(rd.active_customers * 100.0 / cs.cohort_size, 1) AS retention_pct
FROM retention_data rd
INNER JOIN cohort_sizes cs ON rd.cohort_month = cs.cohort_month
WHERE rd.months_since_first BETWEEN 0 AND 12  -- first year
ORDER BY rd.cohort_month, rd.months_since_first;

-- Pivot for visualization (cohort retention heatmap)
SELECT
    TO_CHAR(rd.cohort_month, 'YYYY-MM') AS cohort,
    cs.cohort_size,
    MAX(CASE WHEN months_since_first = 0 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m0,
    MAX(CASE WHEN months_since_first = 1 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m1,
    MAX(CASE WHEN months_since_first = 2 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m2,
    MAX(CASE WHEN months_since_first = 3 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m3,
    MAX(CASE WHEN months_since_first = 6 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m6,
    MAX(CASE WHEN months_since_first = 12 THEN ROUND(active_customers * 100.0 / cs.cohort_size, 0) END) AS m12
FROM retention_data rd
INNER JOIN cohort_sizes cs ON rd.cohort_month = cs.cohort_month
GROUP BY rd.cohort_month, cs.cohort_size
ORDER BY rd.cohort_month;

-- EXPLANATION:
-- Cohort = all customers who made their first purchase in the same month.
-- Retention = what % of the cohort is still active N months later.
-- Month 0 is always 100% (that's when they first purchased by definition).
-- Healthy retention: M1 > 30%, M6 > 15%, M12 > 10% (varies by industry).
-- The pivot format creates the classic "retention triangle" heatmap.
-- This is the single most important metric for subscription/e-commerce businesses.
