-- ============================================
-- Problem 30: Reading EXPLAIN Plans
-- Difficulty: Hard
-- Topics: EXPLAIN, EXPLAIN ANALYZE, scan types, cost estimation
-- ============================================

-- PROBLEM 30a:
-- Use EXPLAIN ANALYZE to compare the performance of different
-- approaches to finding high-value orders. Understand the output.

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, status, total_amount, ...)
-- Indexes: idx_orders_customer, idx_orders_date, idx_orders_status

-- HINT:
-- EXPLAIN shows the planned execution. EXPLAIN ANALYZE actually runs the query.
-- Look for: scan type, estimated vs actual rows, and total cost.

-- SOLUTION:

-- First, understand what EXPLAIN output means:
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT * FROM orders WHERE total_amount > 500;

-- Sample output (your results will vary):
-- Seq Scan on orders  (cost=0.00..15.50 rows=167 width=72) (actual time=0.015..0.089 rows=250 loops=1)
--   Filter: (total_amount > 500.00)
--   Rows Removed by Filter: 250
--   Buffers: shared hit=8
-- Planning Time: 0.085 ms
-- Execution Time: 0.120 ms

-- EXPLANATION of EXPLAIN output:
-- cost=0.00..15.50:  startup cost..total cost (in arbitrary units)
-- rows=167:          estimated number of rows the planner expects
-- width=72:          estimated average row width in bytes
-- actual time:       real execution time in milliseconds
-- rows=250:          actual rows returned (compare to estimate!)
-- loops=1:           how many times this node was executed
-- Buffers:           shared hit = pages read from cache
--                    shared read = pages read from disk
-- Seq Scan:          full table scan (reads every row)


-- ============================================

-- PROBLEM 30b:
-- Compare these three approaches to the same query and explain
-- which is fastest and why.

-- Approach 1: Subquery with IN
EXPLAIN ANALYZE
SELECT * FROM orders
WHERE customer_id IN (
    SELECT customer_id FROM customers WHERE state = 'TX'
);

-- Approach 2: JOIN
EXPLAIN ANALYZE
SELECT o.* FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE c.state = 'TX';

-- Approach 3: EXISTS
EXPLAIN ANALYZE
SELECT * FROM orders o
WHERE EXISTS (
    SELECT 1 FROM customers c
    WHERE c.customer_id = o.customer_id AND c.state = 'TX'
);

-- EXPLANATION:
-- All three are logically equivalent but may produce different plans:
--
-- IN subquery: PostgreSQL often converts to a semi-join (same as EXISTS).
-- JOIN: may produce a Hash Join, Nested Loop, or Merge Join.
-- EXISTS: explicitly a semi-join (stops after first match per outer row).
--
-- Common join strategies:
-- 1. Nested Loop: for each row in A, scan B. Good when A is small or B has an index.
-- 2. Hash Join: builds a hash table from one input, probes with the other. Good for
--    medium-large tables with equality conditions.
-- 3. Merge Join: sorts both inputs, then merges. Good when both are large and sorted.
--
-- Key metrics to compare:
-- - Actual total time (bottom line)
-- - Number of rows at each step (are estimates accurate?)
-- - Buffer usage (more buffers = more I/O)


-- ============================================

-- PROBLEM 30c:
-- Identify and fix a slow query using EXPLAIN ANALYZE.
-- This query is intentionally written to be slow.

-- Slow version:
EXPLAIN ANALYZE
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.customer_id) AS order_count,
    (SELECT SUM(total_amount) FROM orders o WHERE o.customer_id = c.customer_id) AS total_spent,
    (SELECT MAX(order_date) FROM orders o WHERE o.customer_id = c.customer_id) AS last_order
FROM customers c
WHERE c.state = 'TX';

-- Problems:
-- 1. Three correlated subqueries = 3 scans of orders per customer
-- 2. Each subquery independently filters by customer_id

-- Optimized version:
EXPLAIN ANALYZE
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    COALESCE(o_agg.order_count, 0) AS order_count,
    COALESCE(o_agg.total_spent, 0) AS total_spent,
    o_agg.last_order
FROM customers c
LEFT JOIN (
    SELECT
        customer_id,
        COUNT(*) AS order_count,
        SUM(total_amount) AS total_spent,
        MAX(order_date) AS last_order
    FROM orders
    GROUP BY customer_id
) o_agg ON c.customer_id = o_agg.customer_id
WHERE c.state = 'TX';

-- EXPLANATION:
-- The slow version runs 3 subqueries per customer (3 * N scans of orders table).
-- The optimized version scans orders ONCE, aggregates, then joins.
-- Key optimization principles:
--   1. Reduce the number of table scans
--   2. Replace correlated subqueries with JOINs when possible
--   3. Aggregate before joining (reduces join cardinality)
--   4. Always verify with EXPLAIN ANALYZE -- sometimes the optimizer
--      is smarter than you think!

