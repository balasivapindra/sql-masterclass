-- ============================================
-- Problem 17: PARTITION BY Patterns
-- Difficulty: Hard
-- Topics: Multiple partitions, complex frames, combining window functions
-- ============================================

-- PROBLEM 17a:
-- Create a comprehensive employee analytics view that shows each employee's
-- salary relative to: their department average, company average, their
-- manager's salary, and their rank within the department.

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, department_id, manager_id, salary, hire_date, ...)
-- departments(department_id, name, ...)

-- HINT:
-- Use multiple different PARTITION BY clauses in the same query.
-- Combine window functions with self-joins.

-- SOLUTION:
SELECT
    e.first_name || ' ' || e.last_name AS employee,
    d.name AS department,
    e.job_title,
    e.salary,
    -- Department-level comparisons
    ROUND(AVG(e.salary) OVER (PARTITION BY e.department_id), 0) AS dept_avg_salary,
    e.salary - ROUND(AVG(e.salary) OVER (PARTITION BY e.department_id), 0) AS vs_dept_avg,
    RANK() OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS dept_salary_rank,
    COUNT(*) OVER (PARTITION BY e.department_id) AS dept_size,
    -- Company-level comparisons
    ROUND(AVG(e.salary) OVER (), 0) AS company_avg_salary,
    e.salary - ROUND(AVG(e.salary) OVER (), 0) AS vs_company_avg,
    ROUND(PERCENT_RANK() OVER (ORDER BY e.salary)::numeric * 100, 0) AS company_percentile,
    -- Manager comparison
    m.salary AS manager_salary,
    CASE
        WHEN m.salary IS NOT NULL
        THEN ROUND((e.salary::numeric / m.salary) * 100, 1)
        ELSE NULL
    END AS pct_of_manager_salary,
    -- Hire cohort comparison
    ROUND(AVG(e.salary) OVER (
        PARTITION BY EXTRACT(YEAR FROM e.hire_date)
    ), 0) AS hire_year_cohort_avg
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
LEFT JOIN employees m ON e.manager_id = m.employee_id
ORDER BY d.name, e.salary DESC;

-- EXPLANATION:
-- PARTITION BY department_id: window resets for each department.
-- PARTITION BY nothing (empty OVER()): window spans the entire company.
-- PARTITION BY hire year: groups by when employees were hired.
-- Multiple window functions with different partitions in one query is powerful.
-- This creates a comprehensive "how does this employee compare?" view.


-- ============================================

-- PROBLEM 17b:
-- Analyze order patterns: for each order, show its share of daily,
-- weekly, and monthly revenue. This helps identify concentration risk.

-- HINT:
-- Use different DATE_TRUNC levels in PARTITION BY for each time granularity.

-- SOLUTION:
SELECT
    o.order_id,
    o.order_date::date AS order_day,
    o.total_amount,
    -- Daily context
    COUNT(*) OVER (PARTITION BY o.order_date::date) AS daily_order_count,
    SUM(o.total_amount) OVER (PARTITION BY o.order_date::date) AS daily_total,
    ROUND(o.total_amount / NULLIF(SUM(o.total_amount) OVER (PARTITION BY o.order_date::date), 0) * 100, 1)
        AS pct_of_daily,
    -- Weekly context
    SUM(o.total_amount) OVER (PARTITION BY DATE_TRUNC('week', o.order_date)) AS weekly_total,
    ROUND(o.total_amount / NULLIF(SUM(o.total_amount) OVER (PARTITION BY DATE_TRUNC('week', o.order_date)), 0) * 100, 1)
        AS pct_of_weekly,
    -- Monthly context
    SUM(o.total_amount) OVER (PARTITION BY DATE_TRUNC('month', o.order_date)) AS monthly_total,
    ROUND(o.total_amount / NULLIF(SUM(o.total_amount) OVER (PARTITION BY DATE_TRUNC('month', o.order_date)), 0) * 100, 1)
        AS pct_of_monthly,
    -- Flag high-concentration orders (single order > 20% of daily revenue)
    CASE
        WHEN o.total_amount / NULLIF(SUM(o.total_amount) OVER (PARTITION BY o.order_date::date), 0) > 0.2
        THEN 'High Concentration'
        ELSE 'Normal'
    END AS concentration_flag
FROM orders o
WHERE o.status NOT IN ('cancelled', 'returned')
ORDER BY o.order_date DESC
LIMIT 50;

-- EXPLANATION:
-- Three levels of PARTITION BY in one query: daily, weekly, monthly.
-- Each creates a different aggregation scope without separate GROUP BY queries.
-- Concentration risk: if one order is >20% of daily revenue, losing that
-- customer would significantly impact metrics.


-- ============================================

-- PROBLEM 17c:
-- Compute a "gap and island" analysis: identify consecutive months
-- where revenue grew (islands of growth) vs declined (islands of decline).

-- HINT:
-- Use LAG to compare each month to the previous, ROW_NUMBER to find
-- consecutive sequences, then group by the "island" identifier.

-- SOLUTION:
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        SUM(total_amount) AS revenue
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
),
with_trend AS (
    SELECT
        month,
        revenue,
        LAG(revenue) OVER (ORDER BY month) AS prev_revenue,
        CASE
            WHEN revenue > LAG(revenue) OVER (ORDER BY month) THEN 'growth'
            WHEN revenue < LAG(revenue) OVER (ORDER BY month) THEN 'decline'
            ELSE 'flat'
        END AS trend
    FROM monthly_revenue
),
with_islands AS (
    SELECT
        *,
        -- The island trick: ROW_NUMBER overall minus ROW_NUMBER within each trend
        -- creates a constant value for consecutive runs of the same trend
        ROW_NUMBER() OVER (ORDER BY month)
        - ROW_NUMBER() OVER (PARTITION BY trend ORDER BY month) AS island_id
    FROM with_trend
    WHERE trend IS NOT NULL  -- exclude first month (no previous)
)
SELECT
    trend,
    island_id,
    MIN(month) AS streak_start,
    MAX(month) AS streak_end,
    COUNT(*) AS streak_months,
    ROUND(AVG(revenue), 2) AS avg_revenue_in_streak,
    ROUND(MIN(revenue), 2) AS min_revenue_in_streak,
    ROUND(MAX(revenue), 2) AS max_revenue_in_streak
FROM with_islands
GROUP BY trend, island_id
HAVING COUNT(*) >= 2  -- only show streaks of 2+ months
ORDER BY MIN(month);

-- EXPLANATION:
-- "Gaps and Islands" is a classic SQL technique for finding consecutive sequences.
-- The trick: if you have consecutive months with the same trend:
--   ROW_NUMBER overall:      1, 2, 3, 4, 5, 6
--   ROW_NUMBER by trend:     1, 2, 3, 1, 2, 1  (resets for each trend group)
--   Difference (island_id):  0, 0, 0, 3, 3, 5  (constant within each island)
-- Grouping by (trend, island_id) gives you each consecutive run.
-- This technique works for any sequence analysis: uptime/downtime, user streaks, etc.
