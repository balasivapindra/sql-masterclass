-- ============================================
-- Problem 33: Table Partitioning
-- Difficulty: Hard
-- Topics: Range partitioning, list partitioning, partition pruning
-- ============================================

-- PROBLEM 33a:
-- Design a partitioned orders table using range partitioning by date.
-- This is essential for large tables (millions of rows).

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, status, total_amount, ...)

-- HINT:
-- PostgreSQL uses declarative partitioning with PARTITION BY RANGE/LIST/HASH.

-- SOLUTION:

-- Create the partitioned table
CREATE TABLE orders_partitioned (
    order_id        SERIAL,
    customer_id     INT NOT NULL,
    order_date      TIMESTAMP NOT NULL,
    status          VARCHAR(20) NOT NULL,
    total_amount    NUMERIC(12,2) NOT NULL,
    discount_pct    NUMERIC(5,2) DEFAULT 0,
    shipping_cost   NUMERIC(8,2) DEFAULT 0,
    payment_method  VARCHAR(30),
    channel         VARCHAR(20) DEFAULT 'web',
    created_at      TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (order_id, order_date)  -- partition key must be in PK
) PARTITION BY RANGE (order_date);

-- Create partitions for each year
CREATE TABLE orders_2021 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2021-01-01') TO ('2022-01-01');
CREATE TABLE orders_2022 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2022-01-01') TO ('2023-01-01');
CREATE TABLE orders_2023 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2023-01-01') TO ('2024-01-01');
CREATE TABLE orders_2024 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2024-01-01') TO ('2025-01-01');
CREATE TABLE orders_2025 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2025-01-01') TO ('2026-01-01');

-- Default partition catches anything outside defined ranges
CREATE TABLE orders_default PARTITION OF orders_partitioned DEFAULT;

-- Indexes are created per partition automatically
CREATE INDEX idx_orders_part_customer ON orders_partitioned (customer_id);
CREATE INDEX idx_orders_part_status ON orders_partitioned (status);

-- EXPLANATION:
-- PARTITION BY RANGE (order_date): each partition covers a date range.
-- FOR VALUES FROM (...) TO (...): FROM is inclusive, TO is exclusive.
-- The partition key MUST be part of the PRIMARY KEY (PostgreSQL requirement).
-- When you query with a filter on order_date, PostgreSQL "prunes" partitions:
--   WHERE order_date >= '2024-06-01' only scans orders_2024, skipping all others.
-- Default partition catches orphan rows (important for data integrity).


-- ============================================

-- PROBLEM 33b:
-- Demonstrate partition pruning and explain when it works.

-- HINT:
-- Run EXPLAIN to see which partitions are scanned.

-- SOLUTION:

-- This query should ONLY scan the 2024 partition
EXPLAIN ANALYZE
SELECT * FROM orders_partitioned
WHERE order_date >= '2024-06-01' AND order_date < '2024-12-01';
-- Expected: only orders_2024 appears in the plan

-- This query should scan 2023 and 2024 partitions
EXPLAIN ANALYZE
SELECT * FROM orders_partitioned
WHERE order_date >= '2023-06-01' AND order_date < '2024-06-01';
-- Expected: orders_2023 and orders_2024 in the plan

-- WARNING: This query CANNOT prune (function on partition key)
EXPLAIN ANALYZE
SELECT * FROM orders_partitioned
WHERE EXTRACT(YEAR FROM order_date) = 2024;
-- Expected: scans ALL partitions (the function prevents pruning)

-- EXPLANATION:
-- Partition pruning works when:
--   1. The WHERE clause directly references the partition key
--   2. The comparison is against constants (not functions of the column)
--   3. The query uses =, <, >, <=, >=, BETWEEN, IN
-- Partition pruning does NOT work when:
--   1. A function is applied to the partition key
--   2. The filter is on a non-partition column
--   3. The condition is too complex for the planner to resolve


-- ============================================

-- PROBLEM 33c:
-- Create a list-partitioned table for multi-region data.

-- SOLUTION:
CREATE TABLE events_by_region (
    event_id    SERIAL,
    region      VARCHAR(20) NOT NULL,
    event_type  VARCHAR(50) NOT NULL,
    event_data  JSONB,
    created_at  TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (event_id, region)
) PARTITION BY LIST (region);

CREATE TABLE events_us      PARTITION OF events_by_region FOR VALUES IN ('us-east', 'us-west');
CREATE TABLE events_europe  PARTITION OF events_by_region FOR VALUES IN ('eu-west', 'eu-central');
CREATE TABLE events_asia    PARTITION OF events_by_region FOR VALUES IN ('ap-southeast', 'ap-northeast');
CREATE TABLE events_default PARTITION OF events_by_region DEFAULT;

-- EXPLANATION:
-- LIST partitioning groups specific values into partitions.
-- Useful for: region, country, status, category.
-- Each partition can live on different tablespaces (different disks).
-- Common in multi-tenant systems where each tenant is a partition.

-- Cleanup
DROP TABLE IF EXISTS orders_partitioned CASCADE;
DROP TABLE IF EXISTS events_by_region CASCADE;
