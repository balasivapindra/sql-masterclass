-- ============================================
-- Problem 15: NTILE and Percentiles
-- Difficulty: Medium
-- Topics: NTILE, PERCENT_RANK, CUME_DIST, PERCENTILE_CONT, PERCENTILE_DISC
-- ============================================

-- PROBLEM 15a:
-- Divide customers into 4 equal groups (quartiles) based on their
-- total spending. Show each quartile's statistics.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, ...)
-- orders(order_id, customer_id, total_amount, status, ...)

-- HINT:
-- NTILE(4) divides ordered rows into 4 roughly equal groups.

-- SOLUTION:
WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.tier,
        COALESCE(SUM(o.total_amount), 0) AS total_spent,
        COUNT(o.order_id) AS order_count
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.tier
),
quartiled AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY total_spent DESC) AS spending_quartile
    FROM customer_spending
    WHERE total_spent > 0
)
SELECT
    spending_quartile,
    COUNT(*) AS customer_count,
    ROUND(MIN(total_spent), 2) AS min_spent,
    ROUND(MAX(total_spent), 2) AS max_spent,
    ROUND(AVG(total_spent), 2) AS avg_spent,
    ROUND(SUM(total_spent), 2) AS total_revenue,
    ROUND(AVG(order_count), 1) AS avg_orders
FROM quartiled
GROUP BY spending_quartile
ORDER BY spending_quartile;

-- EXPLANATION:
-- NTILE(N) divides the result set into N approximately equal groups.
-- With 100 rows and NTILE(4): groups 1-25, 26-50, 51-75, 76-100.
-- If rows don't divide evenly, earlier groups get one extra row.
-- Quartile 1 = top 25% spenders, Quartile 4 = bottom 25%.
-- This is the basis of RFM (Recency, Frequency, Monetary) segmentation.


-- ============================================

-- PROBLEM 15b:
-- Calculate the percentile rank of each employee's salary within
-- their department. What percentage of their peers earn less?

-- HINT:
-- PERCENT_RANK returns a value between 0 and 1.
-- CUME_DIST returns the cumulative distribution (% at or below).

-- SOLUTION:
SELECT
    e.first_name || ' ' || e.last_name AS employee,
    d.name AS department,
    e.salary,
    ROUND(PERCENT_RANK() OVER (
        PARTITION BY e.department_id ORDER BY e.salary
    )::numeric * 100, 1) AS percentile_rank,
    ROUND(CUME_DIST() OVER (
        PARTITION BY e.department_id ORDER BY e.salary
    )::numeric * 100, 1) AS cumulative_dist,
    NTILE(10) OVER (
        PARTITION BY e.department_id ORDER BY e.salary
    ) AS salary_decile
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
ORDER BY d.name, e.salary;

-- EXPLANATION:
-- PERCENT_RANK = (rank - 1) / (total rows - 1). Range: 0 to 1.
--   "What fraction of peers have a LOWER salary?"
--   The lowest salary always gets 0; the highest gets 1.
-- CUME_DIST = rank / total rows. Range: > 0 to 1.
--   "What fraction of peers have a salary AT OR BELOW this value?"
--   Always > 0 for the lowest value.
-- Example: PERCENT_RANK 0.75 means "75% of peers earn less."
-- NTILE(10) creates deciles: top 10%, second 10%, etc.


-- ============================================

-- PROBLEM 15c:
-- Find the median, 25th percentile, and 75th percentile of order values
-- by month. Use these to detect months with unusual distributions.

-- HINT:
-- PERCENTILE_CONT calculates exact percentiles (interpolated).
-- It's an ordered-set aggregate, not a window function.

-- SOLUTION:
SELECT
    DATE_TRUNC('month', order_date)::date AS month,
    COUNT(*) AS order_count,
    ROUND(AVG(total_amount), 2) AS mean_value,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY total_amount) AS p25,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY total_amount) AS median,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_amount) AS p75,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_amount)
        - PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY total_amount) AS iqr,
    PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY total_amount) AS p90,
    ROUND(STDDEV(total_amount), 2) AS std_dev
FROM orders
WHERE status NOT IN ('cancelled', 'returned')
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month;

-- EXPLANATION:
-- PERCENTILE_CONT(fraction) WITHIN GROUP (ORDER BY value) computes exact percentiles.
-- PERCENTILE_CONT interpolates between values; PERCENTILE_DISC returns an actual value.
-- IQR (Inter-Quartile Range) = P75 - P25, a robust measure of spread.
-- The median is more robust than the mean for skewed distributions (common with orders).
-- Months where mean >> median suggest a few very large orders pulling the average up.
-- STDDEV measures overall dispersion around the mean.
