-- ============================================
-- Problem 7: Correlated Subqueries
-- Difficulty: Medium
-- Topics: Correlated subqueries, EXISTS, lateral thinking
-- ============================================

-- PROBLEM 7a:
-- For each customer, find their most recent order amount and date.
-- Only include customers who have placed at least 2 orders.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, ...)
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- A correlated subquery in SELECT references the outer query's row.
-- Use a HAVING-style filter via a second correlated subquery.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer_name,
    (SELECT o.total_amount
     FROM orders o
     WHERE o.customer_id = c.customer_id
     ORDER BY o.order_date DESC
     LIMIT 1) AS latest_order_amount,
    (SELECT o.order_date
     FROM orders o
     WHERE o.customer_id = c.customer_id
     ORDER BY o.order_date DESC
     LIMIT 1) AS latest_order_date
FROM customers c
WHERE (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.customer_id) >= 2
ORDER BY latest_order_date DESC NULLS LAST;

-- EXPLANATION:
-- Each correlated subquery executes once per customer row.
-- The subquery in WHERE acts as a filter (>= 2 orders).
-- The subqueries in SELECT fetch the most recent order's details.
-- Note: This pattern has N+1 query characteristics. For better performance,
-- consider using window functions (ROW_NUMBER) or LATERAL joins.


-- ============================================

-- PROBLEM 7b:
-- Find products where the current stock is below the average monthly
-- sales volume for that product (i.e., products at risk of stockout).

-- HINT:
-- Calculate average monthly sales in a correlated subquery and compare
-- to current stock_quantity.

-- SOLUTION:
SELECT
    p.name,
    p.stock_quantity AS current_stock,
    monthly_sales.avg_monthly_qty AS avg_monthly_demand,
    ROUND(p.stock_quantity::numeric / NULLIF(monthly_sales.avg_monthly_qty, 0), 1)
        AS months_of_stock
FROM products p
INNER JOIN LATERAL (
    SELECT COALESCE(
        SUM(oi.quantity)::numeric /
        NULLIF(
            EXTRACT(MONTH FROM AGE(MAX(o.order_date), MIN(o.order_date))),
            0
        ), 0
    ) AS avg_monthly_qty
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE oi.product_id = p.product_id
      AND o.status NOT IN ('cancelled', 'returned')
) monthly_sales ON TRUE
WHERE monthly_sales.avg_monthly_qty > 0
  AND p.stock_quantity < monthly_sales.avg_monthly_qty * 2  -- less than 2 months supply
ORDER BY months_of_stock ASC;

-- EXPLANATION:
-- LATERAL join allows the subquery to reference columns from the outer query.
-- NULLIF prevents division by zero when a product has orders in only one month.
-- We flag products with less than 2 months of stock as at-risk.
-- This is a real-world inventory management query.


-- ============================================

-- PROBLEM 7c:
-- Find departments where every employee earns above the company-wide
-- median salary.

-- HINT:
-- Use NOT EXISTS to check that no employee in the department earns
-- below the median. First compute the median in a subquery.

-- SOLUTION:
WITH company_median AS (
    SELECT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY salary) AS median_salary
    FROM employees
)
SELECT d.name AS department,
       COUNT(e.employee_id) AS employee_count,
       MIN(e.salary) AS min_salary,
       cm.median_salary AS company_median
FROM departments d
INNER JOIN employees e ON d.department_id = e.department_id
CROSS JOIN company_median cm
WHERE NOT EXISTS (
    SELECT 1 FROM employees e2
    WHERE e2.department_id = d.department_id
      AND e2.salary <= cm.median_salary
)
GROUP BY d.department_id, d.name, cm.median_salary
ORDER BY min_salary DESC;

-- EXPLANATION:
-- PERCENTILE_CONT(0.5) calculates the true median (interpolated).
-- NOT EXISTS checks: "there is no employee in this department earning <= median."
-- If the subquery returns no rows, the department qualifies.
-- This is the "for all" logical pattern: "for all employees in dept, salary > median"
-- is equivalent to "there does not exist an employee in dept with salary <= median."
