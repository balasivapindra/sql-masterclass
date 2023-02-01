-- ============================================
-- Problem 4: Subqueries
-- Difficulty: Easy
-- Topics: Scalar subqueries, IN subqueries, EXISTS, derived tables
-- ============================================

-- PROBLEM 4a:
-- Find all employees who earn more than the average salary in their
-- own department. Show their name, salary, department, and how much
-- above the department average they earn.

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, department_id, salary, ...)
-- departments(department_id, name, ...)

-- HINT:
-- Use a correlated subquery to compute the avg salary per department,
-- then compare each employee's salary to their department's average.

-- SOLUTION:
SELECT
    e.first_name,
    e.last_name,
    d.name AS department,
    e.salary,
    ROUND(e.salary - dept_avg.avg_salary, 2) AS above_avg
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
INNER JOIN (
    SELECT department_id, AVG(salary) AS avg_salary
    FROM employees
    GROUP BY department_id
) dept_avg ON e.department_id = dept_avg.department_id
WHERE e.salary > dept_avg.avg_salary
ORDER BY above_avg DESC;

-- EXPLANATION:
-- The derived table (subquery in FROM) calculates each department's average salary.
-- We join it back to employees and filter those above their department's average.
-- Alternative with correlated subquery:
--   WHERE e.salary > (SELECT AVG(salary) FROM employees e2
--                     WHERE e2.department_id = e.department_id)


-- ============================================

-- PROBLEM 4b:
-- Find products that have never been ordered.

-- HINT:
-- Use NOT EXISTS or NOT IN with a subquery on order_items.

-- SOLUTION:
-- Approach 1: NOT EXISTS (preferred for performance)
SELECT p.name, p.price, p.stock_quantity
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.name;

-- Approach 2: NOT IN (be careful with NULLs!)
-- SELECT p.name, p.price, p.stock_quantity
-- FROM products p
-- WHERE p.product_id NOT IN (
--     SELECT DISTINCT product_id FROM order_items
--     WHERE product_id IS NOT NULL  -- important: NULL in NOT IN breaks everything
-- );

-- EXPLANATION:
-- NOT EXISTS returns TRUE when the subquery returns zero rows.
-- NOT EXISTS is generally preferred over NOT IN because:
-- 1. NOT IN behaves unexpectedly if the subquery returns any NULL values
--    (the entire NOT IN returns NULL/unknown, filtering out all rows).
-- 2. NOT EXISTS can short-circuit once it finds one matching row.


-- ============================================

-- PROBLEM 4c:
-- Find the most expensive product in each category using a subquery.
-- Show the category name, product name, and price.

-- HINT:
-- Use a correlated subquery in WHERE to check if a product's price
-- equals the MAX price for its category.

-- SOLUTION:
SELECT
    cat.name AS category,
    p.name AS product,
    p.price
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE p.price = (
    SELECT MAX(p2.price)
    FROM products p2
    WHERE p2.category_id = p.category_id
)
ORDER BY p.price DESC;

-- EXPLANATION:
-- The correlated subquery runs once per product, finding the max price
-- in that product's category. If a product's price matches, it's included.
-- Note: if two products tie for the highest price, both will appear.
-- Alternative: use ROW_NUMBER() window function (covered in Section 03).
