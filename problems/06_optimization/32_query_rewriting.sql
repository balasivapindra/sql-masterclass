-- ============================================
-- Problem 32: Query Rewriting
-- Difficulty: Hard
-- Topics: Query optimization patterns, anti-patterns, rewrites
-- ============================================

-- PROBLEM 32a:
-- Rewrite these common anti-patterns into optimized queries.

-- ANTI-PATTERN 1: Function on indexed column in WHERE
-- BAD: prevents index use
EXPLAIN ANALYZE
SELECT * FROM orders
WHERE EXTRACT(YEAR FROM order_date) = 2024;

-- GOOD: use sargable (Search ARGument ABLE) predicates
EXPLAIN ANALYZE
SELECT * FROM orders
WHERE order_date >= '2024-01-01'
  AND order_date < '2025-01-01';

-- EXPLANATION:
-- Wrapping a column in a function (EXTRACT, LOWER, CAST) prevents the
-- optimizer from using an index on that column. This is called a "non-sargable"
-- predicate. Rewrite to compare the raw column to computed constants.


-- ============================================

-- ANTI-PATTERN 2: SELECT * when you only need specific columns
-- BAD: reads unnecessary data, prevents covering index scans
SELECT * FROM orders WHERE customer_id = 42;

-- GOOD: select only needed columns
SELECT order_id, order_date, total_amount, status
FROM orders WHERE customer_id = 42;

-- EXPLANATION:
-- SELECT * reads all columns from disk even if you only need 3.
-- With a covering index on (customer_id) INCLUDE (order_id, order_date, total_amount, status),
-- the optimized query can use an Index Only Scan (never touches the table).


-- ============================================

-- ANTI-PATTERN 3: Using DISTINCT to mask a bad JOIN
-- BAD: the JOIN produces duplicates, DISTINCT hides the problem
SELECT DISTINCT c.customer_id, c.first_name, c.last_name
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id;

-- GOOD: use EXISTS (no duplicates to begin with)
SELECT c.customer_id, c.first_name, c.last_name
FROM customers c
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

-- EXPLANATION:
-- The JOIN creates one row per order, then DISTINCT removes duplicates.
-- EXISTS stops at the first match -- more efficient when you just need
-- "does a matching row exist?" rather than the matching rows themselves.


-- ============================================

-- PROBLEM 32b:
-- Optimize this reporting query that currently runs slowly.

-- SLOW VERSION:
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    c.state,
    o.order_id,
    o.total_amount,
    (SELECT name FROM products p
     INNER JOIN order_items oi ON p.product_id = oi.product_id
     WHERE oi.order_id = o.order_id
     ORDER BY oi.unit_price DESC LIMIT 1) AS most_expensive_item,
    (SELECT SUM(oi2.quantity * oi2.unit_price)
     FROM order_items oi2
     WHERE oi2.order_id = o.order_id) AS computed_total,
    (SELECT COUNT(DISTINCT o2.order_id)
     FROM orders o2
     WHERE o2.customer_id = c.customer_id) AS customer_order_count
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
WHERE o.status = 'delivered'
  AND LOWER(c.state) = 'tx'  -- anti-pattern: function on column
ORDER BY o.total_amount DESC
LIMIT 20;

-- OPTIMIZED VERSION:
WITH customer_order_counts AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS order_count
    FROM orders
    GROUP BY customer_id
),
order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS computed_total
    FROM order_items
    GROUP BY order_id
),
top_items AS (
    SELECT DISTINCT ON (oi.order_id)
        oi.order_id,
        p.name AS product_name
    FROM order_items oi
    INNER JOIN products p ON oi.product_id = p.product_id
    ORDER BY oi.order_id, oi.unit_price DESC
)
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    c.state,
    o.order_id,
    o.total_amount,
    ti.product_name AS most_expensive_item,
    ot.computed_total,
    coc.order_count AS customer_order_count
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN customer_order_counts coc ON c.customer_id = coc.customer_id
LEFT JOIN order_totals ot ON o.order_id = ot.order_id
LEFT JOIN top_items ti ON o.order_id = ti.order_id
WHERE o.status = 'delivered'
  AND c.state = 'TX'  -- direct comparison, no function
ORDER BY o.total_amount DESC
LIMIT 20;

-- EXPLANATION:
-- Problems in the slow version:
-- 1. Three correlated subqueries in SELECT (run per row)
-- 2. LOWER(c.state) prevents index use on state column
-- Optimizations applied:
-- 1. Pre-compute aggregations in CTEs (single table scan each)
-- 2. JOIN results instead of per-row subqueries
-- 3. Remove function from WHERE clause (compare directly to 'TX')
-- 4. DISTINCT ON is PostgreSQL's efficient "first row per group" pattern
