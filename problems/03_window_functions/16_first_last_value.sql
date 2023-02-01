-- ============================================
-- Problem 16: FIRST_VALUE and LAST_VALUE
-- Difficulty: Medium
-- Topics: FIRST_VALUE, LAST_VALUE, NTH_VALUE, frame boundaries
-- ============================================

-- PROBLEM 16a:
-- For each department, show every employee alongside the highest-paid
-- and lowest-paid employee in their department (without GROUP BY).

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, department_id, salary, ...)
-- departments(department_id, name, ...)

-- HINT:
-- FIRST_VALUE with ORDER BY salary DESC gives the highest-paid.
-- LAST_VALUE needs explicit frame bounds to see the entire partition.

-- SOLUTION:
SELECT
    d.name AS department,
    e.first_name || ' ' || e.last_name AS employee,
    e.salary,
    FIRST_VALUE(e.first_name || ' ' || e.last_name) OVER (
        PARTITION BY e.department_id
        ORDER BY e.salary DESC
    ) AS highest_paid_employee,
    FIRST_VALUE(e.salary) OVER (
        PARTITION BY e.department_id
        ORDER BY e.salary DESC
    ) AS highest_salary,
    LAST_VALUE(e.first_name || ' ' || e.last_name) OVER (
        PARTITION BY e.department_id
        ORDER BY e.salary DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS lowest_paid_employee,
    LAST_VALUE(e.salary) OVER (
        PARTITION BY e.department_id
        ORDER BY e.salary DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS lowest_salary,
    e.salary - FIRST_VALUE(e.salary) OVER (
        PARTITION BY e.department_id ORDER BY e.salary DESC
    ) AS gap_from_top,
    ROUND(e.salary::numeric / NULLIF(FIRST_VALUE(e.salary) OVER (
        PARTITION BY e.department_id ORDER BY e.salary DESC
    ), 0) * 100, 1) AS pct_of_highest
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
ORDER BY d.name, e.salary DESC;

-- EXPLANATION:
-- FIRST_VALUE returns the first row's value in the window frame.
-- LAST_VALUE returns the last row's value in the window frame.
--
-- CRITICAL GOTCHA: The default frame with ORDER BY is:
--   RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
-- This means LAST_VALUE only sees up to the CURRENT row, NOT the entire partition!
-- You MUST specify ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
-- to get the true last value of the entire partition.
-- FIRST_VALUE doesn't have this problem because it always sees the first row.


-- ============================================

-- PROBLEM 16b:
-- For each customer's orders, show the first product they ever purchased,
-- their most recent product, and the second item they bought.

-- HINT:
-- Use FIRST_VALUE, LAST_VALUE, and NTH_VALUE window functions.

-- SOLUTION:
WITH customer_purchases AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        o.order_date,
        p.name AS product_name,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_id ORDER BY o.order_date, oi.item_id
        ) AS purchase_seq
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    WHERE o.status NOT IN ('cancelled')
)
SELECT DISTINCT
    customer,
    FIRST_VALUE(product_name) OVER w AS first_product_purchased,
    NTH_VALUE(product_name, 2) OVER (
        PARTITION BY customer_id
        ORDER BY purchase_seq
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS second_product_purchased,
    LAST_VALUE(product_name) OVER w AS most_recent_product,
    COUNT(*) OVER (PARTITION BY customer_id) AS total_items_purchased
FROM customer_purchases
WINDOW w AS (
    PARTITION BY customer_id
    ORDER BY purchase_seq
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
)
ORDER BY customer;

-- EXPLANATION:
-- NTH_VALUE(column, N) returns the Nth row's value in the frame.
-- NTH_VALUE also needs the full frame specification to work correctly.
-- DISTINCT removes duplicate rows (one per purchase) since we want one row per customer.
-- This pattern is useful for analyzing customer journey / first-touch attribution.


-- ============================================

-- PROBLEM 16c:
-- For monthly revenue, show the best month, worst month, and the very
-- first month's revenue alongside each month. Calculate growth from
-- the first month.

-- HINT:
-- Combine FIRST_VALUE with different ORDER BY to get best/worst.

-- SOLUTION:
WITH monthly_rev AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        SUM(total_amount) AS revenue
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    month,
    revenue,
    FIRST_VALUE(revenue) OVER (ORDER BY month) AS first_month_revenue,
    FIRST_VALUE(month) OVER (ORDER BY revenue DESC) AS best_month,
    FIRST_VALUE(revenue) OVER (ORDER BY revenue DESC) AS best_month_revenue,
    FIRST_VALUE(month) OVER (ORDER BY revenue ASC) AS worst_month,
    FIRST_VALUE(revenue) OVER (ORDER BY revenue ASC) AS worst_month_revenue,
    ROUND(
        (revenue - FIRST_VALUE(revenue) OVER (ORDER BY month))
        / NULLIF(FIRST_VALUE(revenue) OVER (ORDER BY month), 0) * 100, 1
    ) AS growth_from_start_pct
FROM monthly_rev
ORDER BY month;

-- EXPLANATION:
-- FIRST_VALUE with ORDER BY month: the chronologically first month.
-- FIRST_VALUE with ORDER BY revenue DESC: the highest-revenue month.
-- FIRST_VALUE with ORDER BY revenue ASC: the lowest-revenue month.
-- The growth calculation shows percentage change from the very first month.
-- These anchor values help contextualize each month's performance.
