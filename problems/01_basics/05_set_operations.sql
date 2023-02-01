-- ============================================
-- Problem 5: Set Operations
-- Difficulty: Easy
-- Topics: UNION, UNION ALL, INTERSECT, EXCEPT
-- ============================================

-- PROBLEM 5a:
-- Create a unified contact list of all customers AND employees.
-- Include their name, email, and role ('Customer' or 'Employee').
-- Remove any duplicates by email.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, email, ...)
-- employees(employee_id, first_name, last_name, email, ...)

-- HINT:
-- UNION removes duplicates; UNION ALL keeps them.
-- Add a literal column to identify the source.

-- SOLUTION:
SELECT first_name, last_name, email, 'Customer' AS role
FROM customers
UNION
SELECT first_name, last_name, email, 'Employee' AS role
FROM employees
ORDER BY role, last_name, first_name;

-- EXPLANATION:
-- UNION combines result sets and removes duplicate rows across ALL columns.
-- UNION ALL would be faster (no dedup step) but could show duplicates.
-- Both queries must have the same number of columns with compatible types.
-- ORDER BY applies to the final combined result.


-- ============================================

-- PROBLEM 5b:
-- Find customers who placed orders in BOTH 2022 AND 2023
-- (i.e., customers active in both years).

-- HINT:
-- Use INTERSECT between two queries: one for 2022 customers, one for 2023.

-- SOLUTION:
SELECT customer_id
FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2022
INTERSECT
SELECT customer_id
FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2023;

-- To see their names:
SELECT c.first_name, c.last_name, c.email
FROM customers c
WHERE c.customer_id IN (
    SELECT customer_id FROM orders
    WHERE EXTRACT(YEAR FROM order_date) = 2022
    INTERSECT
    SELECT customer_id FROM orders
    WHERE EXTRACT(YEAR FROM order_date) = 2023
)
ORDER BY c.last_name;

-- EXPLANATION:
-- INTERSECT returns only rows that appear in BOTH result sets.
-- This finds customer_ids present in both the 2022 and 2023 order sets.
-- Alternative: self-join or GROUP BY with HAVING COUNT(DISTINCT year) = 2.


-- ============================================

-- PROBLEM 5c:
-- Find products that were ordered in 2022 but NOT in 2023
-- (products that lost traction).

-- HINT:
-- EXCEPT returns rows in the first set that are NOT in the second set.

-- SOLUTION:
SELECT DISTINCT p.name, p.price
FROM products p
INNER JOIN order_items oi ON p.product_id = oi.product_id
INNER JOIN orders o ON oi.order_id = o.order_id
WHERE EXTRACT(YEAR FROM o.order_date) = 2022
  AND p.product_id IN (
    SELECT oi2.product_id FROM order_items oi2
    INNER JOIN orders o2 ON oi2.order_id = o2.order_id
    WHERE EXTRACT(YEAR FROM o2.order_date) = 2022
    EXCEPT
    SELECT oi3.product_id FROM order_items oi3
    INNER JOIN orders o3 ON oi3.order_id = o3.order_id
    WHERE EXTRACT(YEAR FROM o3.order_date) = 2023
  )
ORDER BY p.name;

-- EXPLANATION:
-- EXCEPT removes rows from the first set that also appear in the second set.
-- It's the set-theory equivalent of "A minus B" or "A \ B".
-- This is useful for churn analysis: finding things that existed before but not now.
-- EXCEPT ALL preserves duplicates; plain EXCEPT removes them.
