-- ============================================
-- Problem 12: LEAD and LAG
-- Difficulty: Medium
-- Topics: LEAD, LAG, comparing consecutive rows, gap analysis
-- ============================================

-- PROBLEM 12a:
-- For each month's revenue, show the previous month's revenue and
-- calculate the month-over-month growth rate as a percentage.

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, status, total_amount, ...)

-- HINT:
-- Aggregate to monthly revenue first, then use LAG to access the previous row.

-- SOLUTION:
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        SUM(total_amount) AS revenue,
        COUNT(*) AS order_count
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    month,
    revenue,
    order_count,
    LAG(revenue, 1) OVER (ORDER BY month)  AS prev_month_revenue,
    LAG(revenue, 2) OVER (ORDER BY month)  AS two_months_ago,
    ROUND(
        (revenue - LAG(revenue, 1) OVER (ORDER BY month))
        / NULLIF(LAG(revenue, 1) OVER (ORDER BY month), 0)
        * 100, 1
    ) AS mom_growth_pct,
    ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)
        AS three_month_avg
FROM monthly_revenue
ORDER BY month;

-- EXPLANATION:
-- LAG(column, N) accesses the value N rows BEFORE the current row (default N=1).
-- LEAD(column, N) accesses the value N rows AFTER the current row.
-- Both return NULL when there's no row to reference (first/last rows).
-- MoM growth = (current - previous) / previous * 100.
-- NULLIF prevents division by zero if previous month revenue was 0.
-- The 3-month rolling average smooths out noise in the trend.


-- ============================================

-- PROBLEM 12b:
-- Analyze each employee's salary relative to the person hired
-- just before them and just after them in the same department.

-- HINT:
-- LEAD and LAG partitioned by department, ordered by hire_date.

-- SOLUTION:
SELECT
    e.first_name || ' ' || e.last_name AS employee,
    d.name AS department,
    e.hire_date,
    e.salary,
    LAG(e.salary)  OVER w AS prev_hire_salary,
    LEAD(e.salary) OVER w AS next_hire_salary,
    LAG(e.first_name || ' ' || e.last_name)  OVER w AS prev_hire_name,
    LEAD(e.first_name || ' ' || e.last_name) OVER w AS next_hire_name,
    e.salary - LAG(e.salary) OVER w AS salary_diff_from_prev,
    CASE
        WHEN e.salary > LAG(e.salary) OVER w  THEN 'Higher'
        WHEN e.salary < LAG(e.salary) OVER w  THEN 'Lower'
        WHEN e.salary = LAG(e.salary) OVER w  THEN 'Same'
        ELSE 'First Hire'
    END AS vs_previous_hire
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
WINDOW w AS (PARTITION BY e.department_id ORDER BY e.hire_date)
ORDER BY d.name, e.hire_date;

-- EXPLANATION:
-- WINDOW clause defines a named window specification that can be reused.
-- This avoids repeating "PARTITION BY ... ORDER BY ..." for every function.
-- LAG gives previous hire's salary; LEAD gives next hire's salary.
-- This analysis reveals salary inflation/deflation trends in hiring.


-- ============================================

-- PROBLEM 12c:
-- For each customer's orders, calculate the time gap to their next order.
-- Identify customers whose gap is increasing (potential churn signal).

-- HINT:
-- Use LEAD to get the next order date, subtract to get the gap.

-- SOLUTION:
WITH order_gaps AS (
    SELECT
        o.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        o.order_id,
        o.order_date,
        LEAD(o.order_date) OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS next_order_date,
        EXTRACT(DAY FROM
            LEAD(o.order_date) OVER (PARTITION BY o.customer_id ORDER BY o.order_date)
            - o.order_date
        ) AS days_to_next_order,
        ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS order_seq
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.status NOT IN ('cancelled')
)
SELECT
    customer,
    order_seq,
    order_date::date,
    next_order_date::date,
    days_to_next_order,
    LAG(days_to_next_order) OVER (PARTITION BY customer_id ORDER BY order_seq)
        AS prev_gap_days,
    CASE
        WHEN days_to_next_order IS NULL THEN 'Latest Order'
        WHEN days_to_next_order > LAG(days_to_next_order)
             OVER (PARTITION BY customer_id ORDER BY order_seq) * 1.5
        THEN 'Gap Increasing - Churn Risk'
        ELSE 'Normal'
    END AS gap_trend
FROM order_gaps
WHERE customer_id IN (
    SELECT customer_id FROM orders
    GROUP BY customer_id HAVING COUNT(*) >= 4
)
ORDER BY customer, order_seq;

-- EXPLANATION:
-- LEAD gives us the next order date; subtracting dates gives the gap.
-- We then use LAG on the gap itself to compare consecutive gaps.
-- If the current gap is 1.5x the previous gap, we flag it.
-- This is a practical churn prediction signal used in retention analytics.
