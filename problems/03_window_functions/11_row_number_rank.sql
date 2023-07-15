-- ============================================
-- Problem 11: ROW_NUMBER and RANK
-- Difficulty: Medium
-- Topics: ROW_NUMBER, RANK, DENSE_RANK, PARTITION BY, ORDER BY
-- ============================================

-- PROBLEM 11a:
-- Find the top 3 highest-paid employees in each department.
-- Show their rank, name, department, and salary.

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, department_id, salary, ...)
-- departments(department_id, name, ...)

-- HINT:
-- Use ROW_NUMBER() or RANK() with PARTITION BY department.
-- Filter in a CTE or subquery since you can't use window functions in WHERE.

-- SOLUTION:
WITH ranked_employees AS (
    SELECT
        e.first_name || ' ' || e.last_name AS employee,
        d.name AS department,
        e.salary,
        ROW_NUMBER() OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS rn,
        RANK()       OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS rnk,
        DENSE_RANK() OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS dense_rnk
    FROM employees e
    INNER JOIN departments d ON e.department_id = d.department_id
)
SELECT department, employee, salary, rn, rnk, dense_rnk
FROM ranked_employees
WHERE rn <= 3
ORDER BY department, rn;

-- EXPLANATION:
-- ROW_NUMBER: assigns unique sequential numbers (1,2,3). Ties get arbitrary order.
-- RANK: ties get the same rank, but the next rank is skipped (1,1,3).
-- DENSE_RANK: ties get the same rank, next rank is NOT skipped (1,1,2).
--
-- PARTITION BY creates independent windows per department.
-- ORDER BY within the window determines the ranking order.
--
-- You CANNOT filter window functions directly in WHERE (they're computed after WHERE).
-- Solution: wrap in a CTE/subquery, then filter.
--
-- When to use which:
-- ROW_NUMBER: "give me exactly N rows per group" (e.g., top 3)
-- RANK: "include all ties" (e.g., all employees tied for 3rd place)
-- DENSE_RANK: "include all ties without gaps" (better for display/reporting)


-- ============================================

-- PROBLEM 11b:
-- Rank products by revenue within each category. Show the product name,
-- category, total revenue, and its rank. Include all products even if
-- they have zero revenue.

-- HINT:
-- LEFT JOIN from products to order_items to include zero-revenue products.
-- Use DENSE_RANK to handle ties.

-- SOLUTION:
WITH product_revenue AS (
    SELECT
        p.product_id,
        p.name AS product_name,
        cat.name AS category,
        COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_revenue
    FROM products p
    INNER JOIN categories cat ON p.category_id = cat.category_id
    LEFT JOIN order_items oi ON p.product_id = oi.product_id
    LEFT JOIN orders o ON oi.order_id = o.order_id
                      AND o.status = 'delivered'
    GROUP BY p.product_id, p.name, cat.name
)
SELECT
    category,
    product_name,
    total_revenue,
    DENSE_RANK() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS revenue_rank,
    ROUND(total_revenue * 100.0 / NULLIF(SUM(total_revenue) OVER (PARTITION BY category), 0), 1)
        AS pct_of_category_revenue
FROM product_revenue
ORDER BY category, revenue_rank;

-- EXPLANATION:
-- We compute revenue in a CTE first, then apply window functions.
-- DENSE_RANK within each category ranks products by revenue.
-- The percentage calculation uses SUM() OVER (PARTITION BY category) to get
-- the category total without an additional GROUP BY.
-- This is a common e-commerce analytics query for product performance review.


-- ============================================

-- PROBLEM 11c:
-- For each order, show the customer's order sequence number
-- (1st order, 2nd order, etc.) and flag whether it was their
-- first order ever.

-- HINT:
-- ROW_NUMBER partitioned by customer, ordered by order_date.

-- SOLUTION:
SELECT
    o.order_id,
    c.first_name || ' ' || c.last_name AS customer,
    o.order_date,
    o.total_amount,
    ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS order_sequence,
    CASE
        WHEN ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date) = 1
        THEN TRUE
        ELSE FALSE
    END AS is_first_order,
    COUNT(*) OVER (PARTITION BY o.customer_id) AS total_customer_orders
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE o.status NOT IN ('cancelled')
ORDER BY c.last_name, o.order_date;

-- EXPLANATION:
-- ROW_NUMBER with PARTITION BY customer_id creates a per-customer sequence.
-- The first order (rn=1) is flagged as is_first_order.
-- COUNT(*) OVER (PARTITION BY customer_id) gives the total without GROUP BY.
-- This pattern is essential for cohort analysis and first-purchase attribution.

