-- ============================================
-- Problem 2: Introduction to JOINs
-- Difficulty: Easy
-- Topics: INNER JOIN, LEFT JOIN, RIGHT JOIN, FULL OUTER JOIN
-- ============================================

-- PROBLEM 2a:
-- List all orders with customer names and product details.
-- Show: customer name, order date, product name, quantity, unit price.
-- Only include delivered orders.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, ...)
-- orders(order_id, customer_id, order_date, status, total_amount, ...)
-- order_items(item_id, order_id, product_id, quantity, unit_price, ...)
-- products(product_id, name, ...)

-- HINT:
-- You need to join 4 tables: customers -> orders -> order_items -> products.
-- Chain INNER JOINs using the foreign key relationships.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer_name,
    o.order_date,
    p.name AS product_name,
    oi.quantity,
    oi.unit_price,
    oi.quantity * oi.unit_price AS line_total
FROM customers c
INNER JOIN orders o       ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products p     ON oi.product_id = p.product_id
WHERE o.status = 'delivered'
ORDER BY o.order_date DESC, customer_name;

-- EXPLANATION:
-- INNER JOIN returns only rows where the join condition matches in BOTH tables.
-- We chain multiple joins to traverse the relationship:
--   customer -> order -> order_item -> product
-- String concatenation with || builds the full name.


-- ============================================

-- PROBLEM 2b:
-- Find all customers who have NEVER placed an order.
-- Return their name, email, and signup date.

-- HINT:
-- A LEFT JOIN keeps all rows from the left table even when there's no match.
-- Check for NULL in the right table's key to find non-matching rows.

-- SOLUTION:
SELECT
    c.first_name,
    c.last_name,
    c.email,
    c.signup_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.signup_date;

-- EXPLANATION:
-- LEFT JOIN returns ALL customers, with NULL for order columns when no match exists.
-- WHERE o.order_id IS NULL filters to only those customers with no orders.
-- This is a classic "anti-join" pattern -- finding rows in A that have no match in B.
-- Alternative: WHERE NOT EXISTS (SELECT 1 FROM orders WHERE customer_id = c.customer_id)


-- ============================================

-- PROBLEM 2c:
-- Show all departments and their employee count, including departments
-- with zero employees. Also show the average salary per department.

-- HINT:
-- LEFT JOIN from departments to employees ensures all departments appear.
-- Use COUNT on a specific column (not *) to correctly count 0 for empty depts.

-- SOLUTION:
SELECT
    d.name AS department,
    COUNT(e.employee_id) AS employee_count,
    COALESCE(ROUND(AVG(e.salary), 2), 0) AS avg_salary,
    COALESCE(SUM(e.salary), 0) AS total_salary_cost
FROM departments d
LEFT JOIN employees e ON d.department_id = e.department_id
GROUP BY d.department_id, d.name
ORDER BY employee_count DESC;

-- EXPLANATION:
-- COUNT(e.employee_id) returns 0 when there are no matching employees (NULLs aren't counted).
-- COUNT(*) would return 1 even for departments with no employees (it counts the row itself).
-- COALESCE replaces NULL with 0 for departments with no employees.
