# SQL Optimization Guide

A practical guide to reading EXPLAIN plans and optimizing PostgreSQL queries.

## Reading EXPLAIN ANALYZE Output

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) SELECT ...;
```

### Key Metrics

| Metric | Meaning |
|--------|---------|
| `cost=0.00..15.50` | Estimated startup..total cost (arbitrary units) |
| `rows=167` | Estimated rows returned |
| `width=72` | Estimated average row width (bytes) |
| `actual time=0.01..0.09` | Real execution time (ms) |
| `rows=250` | Actual rows returned |
| `loops=1` | Number of times this node executed |
| `Buffers: shared hit=8` | Pages read from cache |
| `Buffers: shared read=3` | Pages read from disk |

### Scan Types (Best to Worst for Large Tables)

| Scan Type | When Used | Speed |
|-----------|-----------|-------|
| **Index Only Scan** | All needed columns are in the index | Fastest |
| **Index Scan** | Index used to find rows, table accessed for columns | Fast |
| **Bitmap Index Scan** | Multiple index conditions combined | Good |
| **Sequential Scan** | Full table scan (no useful index) | Slowest for large tables |

> Sequential scans are fine for small tables (< 1000 rows). The optimizer may prefer
> them even when an index exists if it estimates scanning most of the table anyway.

### Join Strategies

| Strategy | Best For | How It Works |
|----------|----------|-------------|
| **Nested Loop** | Small outer table, indexed inner table | For each row in A, look up in B |
| **Hash Join** | Medium tables, equality conditions | Build hash table from smaller input, probe with larger |
| **Merge Join** | Large pre-sorted inputs | Sort both, merge like a zipper |

---

## The Optimization Checklist

### 1. Check for Sequential Scans on Large Tables

```sql
-- Find seq scans in the plan
EXPLAIN ANALYZE SELECT * FROM orders WHERE customer_id = 42;

-- If you see "Seq Scan" on a large table, consider adding an index:
CREATE INDEX idx_orders_customer ON orders(customer_id);
```

### 2. Ensure Sargable Predicates

```sql
-- BAD: function wraps the column -> no index
WHERE EXTRACT(YEAR FROM order_date) = 2024
WHERE LOWER(email) = 'test@email.com'
WHERE price + tax > 100

-- GOOD: column stands alone -> index can be used
WHERE order_date >= '2024-01-01' AND order_date < '2025-01-01'
WHERE email = 'test@email.com'  -- (store lowercase in the first place)
WHERE price > 100 - tax         -- (if tax is a constant)
```

### 3. Design Composite Indexes

```sql
-- Query pattern:
SELECT * FROM orders
WHERE status = 'delivered' AND order_date >= '2024-01-01'
ORDER BY order_date DESC;

-- Optimal index (equality first, then range, then sort):
CREATE INDEX idx_orders_status_date ON orders(status, order_date DESC);

-- The order of columns in a composite index MATTERS:
-- (status, date) supports: WHERE status = X AND date > Y
-- (date, status) supports: WHERE date > Y (but less selective for status filter)
```

### 4. Use Covering Indexes

```sql
-- Query only needs these columns:
SELECT order_id, total_amount FROM orders WHERE customer_id = 42;

-- Covering index (INCLUDE adds non-key columns to leaf pages):
CREATE INDEX idx_orders_cust_cover ON orders(customer_id)
INCLUDE (order_id, total_amount);

-- Result: Index Only Scan (never touches the table!)
```

### 5. Use Partial Indexes

```sql
-- 90% of queries only look at active products
CREATE INDEX idx_products_active ON products(category_id, price)
WHERE is_active = TRUE;

-- Smaller index, faster lookups, less maintenance overhead
```

---

## Common Anti-Patterns and Fixes

### N+1 Queries (Correlated Subqueries)

```sql
-- SLOW: runs a subquery per row
SELECT name,
    (SELECT COUNT(*) FROM orders WHERE customer_id = c.id) AS cnt
FROM customers c;

-- FAST: single scan with JOIN
SELECT c.name, COALESCE(o.cnt, 0) AS cnt
FROM customers c
LEFT JOIN (SELECT customer_id, COUNT(*) AS cnt FROM orders GROUP BY customer_id) o
    ON c.id = o.customer_id;
```

### SELECT * When You Don't Need All Columns

```sql
-- SLOW: reads all columns from disk
SELECT * FROM orders WHERE customer_id = 42;

-- FAST: only reads needed columns (may use covering index)
SELECT order_id, order_date, total_amount
FROM orders WHERE customer_id = 42;
```

### DISTINCT to Hide Bad JOINs

```sql
-- SLOW: JOIN creates duplicates, DISTINCT removes them
SELECT DISTINCT c.name FROM customers c JOIN orders o ON c.id = o.customer_id;

-- FAST: EXISTS avoids duplicates entirely
SELECT c.name FROM customers c
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.id);
```

### OR Conditions That Prevent Index Use

```sql
-- SLOW: OR can prevent index use
SELECT * FROM orders WHERE customer_id = 42 OR total_amount > 1000;

-- FAST: UNION ALL with separate index scans
SELECT * FROM orders WHERE customer_id = 42
UNION ALL
SELECT * FROM orders WHERE total_amount > 1000 AND customer_id != 42;
```

---

## Monitoring and Diagnostics

### Find Slow Queries

```sql
-- Top 10 slowest queries (requires pg_stat_statements extension)
SELECT
    calls,
    ROUND(total_exec_time::numeric, 2) AS total_ms,
    ROUND(mean_exec_time::numeric, 2) AS avg_ms,
    ROUND(stddev_exec_time::numeric, 2) AS stddev_ms,
    rows,
    LEFT(query, 100) AS query_preview
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 10;
```

### Find Unused Indexes

```sql
SELECT
    schemaname || '.' || tablename AS table,
    indexname,
    idx_scan AS times_used,
    pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE idx_scan = 0 AND schemaname = 'public'
ORDER BY pg_relation_size(indexrelid) DESC;
```

### Table Bloat Check

```sql
SELECT
    relname AS table,
    n_live_tup AS live_rows,
    n_dead_tup AS dead_rows,
    ROUND(n_dead_tup * 100.0 / NULLIF(n_live_tup + n_dead_tup, 0), 1) AS dead_pct,
    last_vacuum,
    last_autovacuum
FROM pg_stat_user_tables
WHERE n_dead_tup > 1000
ORDER BY n_dead_tup DESC;
```

---

## Quick Reference: When to Use What

| Situation | Solution |
|-----------|----------|
| Need top-N per group | `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...) <= N` |
| Need running total | `SUM() OVER (ORDER BY ...)` |
| Need previous/next row | `LAG() / LEAD()` |
| Need to fill date gaps | `generate_series()` + `LEFT JOIN` |
| Need hierarchical data | `WITH RECURSIVE` |
| Need multi-level aggregation | `GROUPING SETS / ROLLUP / CUBE` |
| Need to update-or-insert | `INSERT ... ON CONFLICT DO UPDATE` |
| Need fast repeated reads | `MATERIALIZED VIEW` |
| Need to avoid N+1 queries | Pre-aggregate in CTE, then JOIN |
| Need data quality checks | UNION ALL of validation queries |
