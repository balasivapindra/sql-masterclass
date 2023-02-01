-- ============================================
-- Problem 34: Statistics and Optimizer Hints
-- Difficulty: Hard
-- Topics: ANALYZE, pg_stats, extended statistics, planner settings
-- ============================================

-- PROBLEM 34a:
-- Understand and update table statistics. When the optimizer makes
-- bad decisions, it's often because statistics are stale.

-- SCHEMA REFERENCE:
-- pg_stats, pg_statistic, pg_class system catalogs

-- HINT:
-- ANALYZE updates statistics. pg_stats shows what the planner knows.

-- SOLUTION:

-- Update statistics for a specific table
ANALYZE orders;

-- View the statistics the optimizer uses for the orders table
SELECT
    tablename,
    attname AS column_name,
    n_distinct,           -- estimated number of distinct values (-1 = unique)
    null_frac,            -- fraction of NULL values (0.0 to 1.0)
    avg_width,            -- average column width in bytes
    correlation,          -- physical vs logical ordering (-1 to 1)
    most_common_vals,     -- most frequent values
    most_common_freqs,    -- frequencies of most common values
    histogram_bounds      -- distribution boundaries
FROM pg_stats
WHERE tablename = 'orders'
  AND schemaname = 'public'
ORDER BY attname;

-- EXPLANATION:
-- The query optimizer uses these statistics to estimate:
--   - How many rows a filter will return (selectivity)
--   - Which join strategy to use
--   - Whether to use an index or sequential scan
-- n_distinct: -1 means the column is unique (customer_id in primary key)
--             positive number = estimated distinct count
--             negative fraction = fraction of rows that are distinct
-- correlation: 1.0 = physical order matches index order (good for range scans)
--              0.0 = random order (index range scan must jump around)
-- When estimates are wildly wrong, the optimizer picks bad plans.
-- Solution: ANALYZE (updates stats) or increase default_statistics_target.


-- ============================================

-- PROBLEM 34b:
-- Use extended statistics to help the optimizer with correlated columns.

-- HINT:
-- When two columns are correlated (e.g., city and state), the optimizer
-- may underestimate the selectivity of combined filters.

-- SOLUTION:

-- Without extended statistics, the optimizer assumes independence:
-- P(state='TX' AND city='Houston') = P(state='TX') * P(city='Houston')
-- But in reality, Houston is ALWAYS in Texas, so the estimate is too low.

EXPLAIN ANALYZE
SELECT * FROM customers
WHERE state = 'TX' AND city = 'Houston';
-- Check the "rows" estimate vs actual -- likely underestimated

-- Create extended statistics for correlated columns
CREATE STATISTICS stats_customer_state_city (dependencies)
ON state, city FROM customers;

-- Re-analyze to compute the extended statistics
ANALYZE customers;

-- Now run the same query -- the estimate should be more accurate
EXPLAIN ANALYZE
SELECT * FROM customers
WHERE state = 'TX' AND city = 'Houston';

-- EXPLANATION:
-- Extended statistics types:
--   dependencies: captures functional dependencies (city depends on state)
--   ndistinct: captures multi-column distinct counts
--   mcv: captures multi-column most common values (PostgreSQL 14+)
-- Without extended stats, the optimizer assumes columns are independent.
-- This leads to underestimates when columns are correlated.
-- After CREATE STATISTICS + ANALYZE, the optimizer knows about the correlation.


-- ============================================

-- PROBLEM 34c:
-- Use planner hints (via SET commands) when the optimizer consistently
-- makes wrong decisions.

-- HINT:
-- PostgreSQL doesn't have traditional hints, but you can influence
-- the planner with GUC (Grand Unified Configuration) settings.

-- SOLUTION:

-- Force the planner to prefer/avoid certain strategies (session-level)
-- WARNING: Only use these for debugging or when you've proven the optimizer is wrong.

-- Disable hash joins (force nested loop or merge join)
SET enable_hashjoin = OFF;
EXPLAIN ANALYZE
SELECT o.* FROM orders o INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE c.state = 'TX';
SET enable_hashjoin = ON;  -- restore default

-- Disable sequential scans (force index usage)
SET enable_seqscan = OFF;
EXPLAIN ANALYZE
SELECT * FROM orders WHERE total_amount > 500;
SET enable_seqscan = ON;  -- restore default

-- Increase work_mem for hash-heavy queries (session-level)
SET work_mem = '256MB';  -- default is usually 4MB
EXPLAIN ANALYZE
SELECT o.customer_id, COUNT(*), SUM(total_amount)
FROM orders o
GROUP BY o.customer_id;
RESET work_mem;  -- restore default

-- Better approach: use pg_hint_plan extension (if installed)
-- Example: /*+ SeqScan(orders) HashJoin(orders customers) */
--          SELECT ...

-- EXPLANATION:
-- PostgreSQL intentionally avoids per-query hints (unlike Oracle/MySQL).
-- Philosophy: fix the root cause (stats, indexes, schema) rather than
-- applying band-aids.
-- When you MUST influence the planner:
--   1. SET enable_X = OFF: disables a strategy for the session
--   2. SET work_mem: affects hash table sizes and sort buffers
--   3. pg_hint_plan extension: provides Oracle-style per-query hints
--   4. ROWS estimation override: FROM ... ROWS (...) in some contexts
-- ALWAYS RESET after testing to avoid affecting other queries.
-- In production, prefer fixing indexes/statistics over planner overrides.

-- Cleanup
DROP STATISTICS IF EXISTS stats_customer_state_city;
