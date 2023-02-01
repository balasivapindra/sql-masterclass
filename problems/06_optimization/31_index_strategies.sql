-- ============================================
-- Problem 31: Index Strategies
-- Difficulty: Hard
-- Topics: B-tree, composite indexes, covering indexes, partial indexes
-- ============================================

-- PROBLEM 31a:
-- Design optimal indexes for common query patterns on the orders table.
-- Demonstrate the before/after performance difference.

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, status, total_amount, channel, ...)
-- Existing indexes: idx_orders_customer, idx_orders_date, idx_orders_status

-- HINT:
-- Think about which columns appear in WHERE, JOIN, ORDER BY, and SELECT.
-- Column order in composite indexes matters!

-- SOLUTION:

-- Query 1: Find recent high-value orders by status
-- Common dashboard query
EXPLAIN ANALYZE
SELECT order_id, customer_id, order_date, total_amount
FROM orders
WHERE status = 'delivered'
  AND order_date >= CURRENT_DATE - INTERVAL '30 days'
  AND total_amount > 200
ORDER BY order_date DESC;

-- Optimal index: composite on the most selective columns first
CREATE INDEX idx_orders_status_date_amount
ON orders (status, order_date DESC, total_amount)
INCLUDE (customer_id);  -- covering index: includes columns needed in SELECT

-- After creating the index, re-run EXPLAIN ANALYZE to see the improvement.

-- EXPLANATION:
-- Composite index column order strategy:
-- 1. Equality conditions first (status = 'delivered' narrows the most)
-- 2. Range conditions next (order_date >= ...)
-- 3. Additional filters (total_amount > 200)
-- INCLUDE: adds columns to the index leaf pages without adding to the search key.
-- This creates a "covering index" -- the query can be answered entirely from the index
-- without reading the table (Index Only Scan).


-- ============================================

-- PROBLEM 31b:
-- Create a partial index for a common query pattern that only
-- needs active/recent data.

-- HINT:
-- Partial indexes include a WHERE clause, indexing only matching rows.

-- SOLUTION:

-- We often query only non-cancelled orders
-- A full index on 500 rows vs a partial index on ~400 rows

-- Partial index: only index delivered orders
CREATE INDEX idx_orders_delivered_date
ON orders (order_date DESC, customer_id)
WHERE status = 'delivered';

-- Partial index: only active products (skip discontinued)
CREATE INDEX idx_products_active_category
ON products (category_id, price)
WHERE is_active = TRUE;

-- Usage: the query's WHERE must match the index's WHERE condition
EXPLAIN ANALYZE
SELECT * FROM orders
WHERE status = 'delivered'
  AND order_date >= '2024-01-01'
ORDER BY order_date DESC;

-- EXPLANATION:
-- Partial indexes are smaller than full indexes:
--   Full index on orders(order_date): indexes ALL 500 rows
--   Partial index WHERE status='delivered': indexes only ~350 rows
-- Benefits: smaller size, faster updates, better cache utilization.
-- The query's WHERE clause MUST include the index's predicate for the
-- optimizer to consider using it.
-- Common use cases:
--   WHERE is_deleted = FALSE (soft-delete pattern)
--   WHERE status = 'active'
--   WHERE created_at > '2024-01-01' (recent data only)


-- ============================================

-- PROBLEM 31c:
-- Analyze the impact of indexes on write performance.
-- Understand the read/write trade-off.

-- HINT:
-- More indexes = faster reads but slower writes.
-- Use pg_stat_user_indexes to see which indexes are actually used.

-- SOLUTION:

-- Check index usage statistics
SELECT
    schemaname,
    tablename,
    indexname,
    idx_scan AS times_used,
    idx_tup_read AS rows_read_from_index,
    idx_tup_fetch AS rows_fetched_from_table,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY idx_scan DESC;

-- Find unused indexes (candidates for removal)
SELECT
    schemaname || '.' || tablename AS table,
    indexname,
    idx_scan AS scans,
    pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE idx_scan = 0
  AND schemaname = 'public'
ORDER BY pg_relation_size(indexrelid) DESC;

-- Check table size vs total index size
SELECT
    relname AS table_name,
    pg_size_pretty(pg_total_relation_size(oid)) AS total_size,
    pg_size_pretty(pg_relation_size(oid)) AS table_size,
    pg_size_pretty(pg_indexes_size(oid)) AS index_size,
    ROUND(pg_indexes_size(oid)::numeric / NULLIF(pg_relation_size(oid), 0) * 100, 1)
        AS index_to_table_ratio
FROM pg_class
WHERE relkind = 'r' AND relnamespace = 'public'::regnamespace
ORDER BY pg_total_relation_size(oid) DESC;

-- EXPLANATION:
-- Every index adds overhead:
--   INSERT: must update every index (more indexes = slower inserts)
--   UPDATE: must update indexes on modified columns
--   DELETE: must update every index
--   Storage: each index takes disk space
-- Rule of thumb:
--   OLTP (lots of writes): minimize indexes, only add what's needed
--   OLAP (lots of reads): more indexes are acceptable
-- Monitor pg_stat_user_indexes to find unused indexes.
-- If an index has 0 scans after a full business cycle (1 month), consider dropping it.

-- Cleanup (remove practice indexes)
-- DROP INDEX IF EXISTS idx_orders_status_date_amount;
-- DROP INDEX IF EXISTS idx_orders_delivered_date;
-- DROP INDEX IF EXISTS idx_products_active_category;
