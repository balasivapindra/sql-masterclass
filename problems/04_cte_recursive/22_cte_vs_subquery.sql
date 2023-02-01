-- ============================================
-- Problem 22: CTE vs Subquery Performance
-- Difficulty: Hard
-- Topics: CTE materialization, query planning, optimization trade-offs
-- ============================================

-- PROBLEM 22a:
-- Compare the same query written as: nested subqueries, CTEs, and
-- CTEs with MATERIALIZED hint. Find the top customer in each state
-- by total spending.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, state, ...)
-- orders(order_id, customer_id, total_amount, status, ...)

-- HINT:
-- Write all three versions and compare with EXPLAIN ANALYZE.

-- SOLUTION:

-- Version 1: Nested Subqueries (hard to read, optimizer can inline)
SELECT state_customer.*
FROM (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.state,
        (SELECT SUM(o.total_amount)
         FROM orders o
         WHERE o.customer_id = c.customer_id
         AND o.status = 'delivered') AS total_spent,
        ROW_NUMBER() OVER (
            PARTITION BY c.state
            ORDER BY (SELECT SUM(o.total_amount)
                      FROM orders o
                      WHERE o.customer_id = c.customer_id
                      AND o.status = 'delivered') DESC NULLS LAST
        ) AS rn
    FROM customers c
) state_customer
WHERE rn = 1
ORDER BY total_spent DESC;

-- Version 2: CTE (readable, optimizer MAY inline or materialize)
WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.state,
        COALESCE(SUM(o.total_amount), 0) AS total_spent
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.state
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY state ORDER BY total_spent DESC) AS rn
    FROM customer_spending
)
SELECT customer, state, total_spent
FROM ranked
WHERE rn = 1
ORDER BY total_spent DESC;

-- Version 3: MATERIALIZED CTE (forces the CTE to be computed once)
WITH customer_spending AS MATERIALIZED (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.state,
        COALESCE(SUM(o.total_amount), 0) AS total_spent
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.state
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY state ORDER BY total_spent DESC) AS rn
    FROM customer_spending
)
SELECT customer, state, total_spent
FROM ranked
WHERE rn = 1
ORDER BY total_spent DESC;

-- EXPLANATION:
-- PostgreSQL 12+ can inline CTEs (treat them like subqueries) for better plans.
-- Use MATERIALIZED when:
--   1. The CTE is referenced multiple times (avoids recomputation)
--   2. The CTE filters many rows early (smaller intermediate result)
-- Use NOT MATERIALIZED (or default) when:
--   1. The optimizer benefits from pushing predicates into the CTE
--   2. The CTE is referenced only once
-- ALWAYS use EXPLAIN ANALYZE to verify which approach is faster for your data.


-- ============================================

-- PROBLEM 22b:
-- Demonstrate when a CTE referenced multiple times benefits from
-- MATERIALIZED. Build a query that uses the same aggregation twice.

-- HINT:
-- A CTE used in both a JOIN and a subquery benefits from materialization.

-- SOLUTION:

-- Without MATERIALIZED (may compute twice):
WITH product_stats AS (
    SELECT
        product_id,
        SUM(quantity) AS total_sold,
        SUM(quantity * unit_price) AS total_revenue,
        AVG(unit_price) AS avg_selling_price
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY product_id
)
SELECT
    p.name,
    ps.total_sold,
    ps.total_revenue,
    -- Reference 1: direct use
    ps.avg_selling_price,
    -- Reference 2: comparison to overall average
    ps.total_revenue - (SELECT AVG(total_revenue) FROM product_stats) AS vs_avg_revenue,
    -- Reference 3: ranking by percentile
    ROUND(ps.total_revenue * 100.0 / (SELECT SUM(total_revenue) FROM product_stats), 2)
        AS revenue_share_pct
FROM product_stats ps
INNER JOIN products p ON ps.product_id = p.product_id
ORDER BY ps.total_revenue DESC;

-- With MATERIALIZED (guaranteed computed once):
WITH product_stats AS MATERIALIZED (
    SELECT
        product_id,
        SUM(quantity) AS total_sold,
        SUM(quantity * unit_price) AS total_revenue,
        AVG(unit_price) AS avg_selling_price
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY product_id
)
SELECT
    p.name,
    ps.total_sold,
    ps.total_revenue,
    ps.avg_selling_price,
    ps.total_revenue - (SELECT AVG(total_revenue) FROM product_stats) AS vs_avg_revenue,
    ROUND(ps.total_revenue * 100.0 / (SELECT SUM(total_revenue) FROM product_stats), 2)
        AS revenue_share_pct
FROM product_stats ps
INNER JOIN products p ON ps.product_id = p.product_id
ORDER BY ps.total_revenue DESC;

-- EXPLANATION:
-- product_stats is referenced 3 times: in FROM, and in 2 scalar subqueries.
-- Without MATERIALIZED, the optimizer might recompute the aggregation 3 times.
-- With MATERIALIZED, it's computed once and stored in a temp structure.
-- Rule of thumb: if your CTE is expensive AND referenced 2+ times, use MATERIALIZED.
-- If your CTE is simple or referenced once, let the optimizer decide (default).
--
-- To see the difference, run both versions with:
-- EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) <query>;
