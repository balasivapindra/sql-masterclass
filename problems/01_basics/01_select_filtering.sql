-- ============================================
-- Problem 1: SELECT and Filtering
-- Difficulty: Easy
-- Topics: SELECT, WHERE, AND/OR, IN, BETWEEN, LIKE, NULL handling
-- ============================================

-- PROBLEM 1a:
-- Find all products priced between $50 and $150 that are currently active.
-- Return product name, price, and stock quantity, ordered by price descending.

-- SCHEMA REFERENCE:
-- products(product_id, name, category_id, price, cost, stock_quantity, weight_kg, is_active, created_at, updated_at)

-- HINT:
-- Use BETWEEN for range filtering. Remember to include the is_active condition.

-- SOLUTION:
SELECT name, price, stock_quantity
FROM products
WHERE price BETWEEN 50 AND 150
  AND is_active = TRUE
ORDER BY price DESC;

-- EXPLANATION:
-- BETWEEN is inclusive on both ends (equivalent to price >= 50 AND price <= 150).
-- We combine conditions with AND. ORDER BY DESC gives highest prices first.


-- ============================================

-- PROBLEM 1b:
-- Find all customers who signed up in 2023 and are in either
-- 'gold' or 'platinum' tier, living in Texas (TX) or California (CA).

-- HINT:
-- Use EXTRACT(YEAR FROM ...) or date comparison for year filtering.
-- Use IN for checking multiple values.

-- SOLUTION:
SELECT first_name, last_name, email, city, state, tier, signup_date
FROM customers
WHERE EXTRACT(YEAR FROM signup_date) = 2023
  AND tier IN ('gold', 'platinum')
  AND state IN ('TX', 'CA')
ORDER BY signup_date;

-- EXPLANATION:
-- EXTRACT(YEAR FROM date) pulls the year component. IN (...) is cleaner than
-- multiple OR conditions. This query uses three AND conditions that all must be true.


-- ============================================

-- PROBLEM 1c:
-- Find all employees whose email contains 'company.com' and who do NOT
-- have a manager (i.e., they are department heads). Show their name,
-- job title, and salary.

-- HINT:
-- Use IS NULL for checking NULL values, not = NULL.
-- LIKE with % for pattern matching.

-- SOLUTION:
SELECT first_name, last_name, job_title, salary
FROM employees
WHERE email LIKE '%company.com'
  AND manager_id IS NULL
ORDER BY salary DESC;

-- EXPLANATION:
-- NULL comparisons require IS NULL (not = NULL, which always returns NULL/false).
-- LIKE '%pattern' matches any string ending with 'pattern'.
-- These are the VP/C-level employees who report to no one in our org chart.
