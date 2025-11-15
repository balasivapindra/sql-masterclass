# SQL Cheatsheet

Quick reference for PostgreSQL syntax used throughout this masterclass.

## Query Order of Execution

```
FROM / JOIN       -- 1. Identify tables and join them
WHERE             -- 2. Filter rows
GROUP BY          -- 3. Group rows
HAVING            -- 4. Filter groups
SELECT            -- 5. Choose columns and compute expressions
DISTINCT          -- 6. Remove duplicates
ORDER BY          -- 7. Sort results
LIMIT / OFFSET    -- 8. Paginate results
```

> **Important:** Window functions execute between steps 4 (HAVING) and 5 (SELECT).
> This is why you cannot use window functions in WHERE or GROUP BY.

---

## JOINs

```sql
-- INNER JOIN: rows matching in both tables
SELECT * FROM A INNER JOIN B ON A.id = B.a_id;

-- LEFT JOIN: all rows from A, matching rows from B (NULL if no match)
SELECT * FROM A LEFT JOIN B ON A.id = B.a_id;

-- RIGHT JOIN: all rows from B, matching rows from A
SELECT * FROM A RIGHT JOIN B ON A.id = B.a_id;

-- FULL OUTER JOIN: all rows from both, NULL where no match
SELECT * FROM A FULL OUTER JOIN B ON A.id = B.a_id;

-- CROSS JOIN: every combination of rows (cartesian product)
SELECT * FROM A CROSS JOIN B;

-- LATERAL JOIN: subquery can reference outer table
SELECT * FROM A CROSS JOIN LATERAL (
    SELECT * FROM B WHERE B.a_id = A.id LIMIT 3
) sub;

-- SELF JOIN: join a table to itself
SELECT e.name, m.name AS manager
FROM employees e LEFT JOIN employees m ON e.manager_id = m.id;
```

### Anti-Join Patterns (find rows with NO match)

```sql
-- Method 1: LEFT JOIN + IS NULL (most common)
SELECT A.* FROM A LEFT JOIN B ON A.id = B.a_id WHERE B.a_id IS NULL;

-- Method 2: NOT EXISTS (often fastest)
SELECT A.* FROM A WHERE NOT EXISTS (SELECT 1 FROM B WHERE B.a_id = A.id);

-- Method 3: NOT IN (careful with NULLs!)
SELECT A.* FROM A WHERE A.id NOT IN (SELECT a_id FROM B WHERE a_id IS NOT NULL);
```

---

## Window Functions

```sql
-- Syntax
function_name() OVER (
    [PARTITION BY col1, col2]        -- divide into groups
    [ORDER BY col3 [ASC|DESC]]       -- sort within groups
    [frame_clause]                    -- define the window frame
)

-- Ranking
ROW_NUMBER() OVER (ORDER BY col)        -- 1, 2, 3, 4 (no ties)
RANK() OVER (ORDER BY col)              -- 1, 1, 3, 4 (ties skip)
DENSE_RANK() OVER (ORDER BY col)        -- 1, 1, 2, 3 (ties don't skip)
NTILE(4) OVER (ORDER BY col)            -- divide into 4 groups

-- Value access
LAG(col, n)  OVER (ORDER BY col)        -- value n rows BEFORE
LEAD(col, n) OVER (ORDER BY col)        -- value n rows AFTER
FIRST_VALUE(col) OVER (ORDER BY col)    -- first value in frame
LAST_VALUE(col) OVER (... ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)
NTH_VALUE(col, n) OVER (...)            -- nth value in frame

-- Aggregates as window functions
SUM(col) OVER (ORDER BY date)           -- running total
AVG(col) OVER (... ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)  -- 7-day moving avg
COUNT(*) OVER (PARTITION BY grp)        -- count per group without GROUP BY

-- Percentiles
PERCENT_RANK() OVER (ORDER BY col)      -- 0.0 to 1.0
CUME_DIST() OVER (ORDER BY col)         -- cumulative distribution
```

### Frame Specifications

```sql
ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW    -- default with ORDER BY
ROWS BETWEEN 6 PRECEDING AND CURRENT ROW            -- last 7 rows
ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING     -- current to end
ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING  -- entire partition
ROWS BETWEEN 3 PRECEDING AND 3 FOLLOWING             -- centered window

-- ROWS vs RANGE:
-- ROWS: count physical rows
-- RANGE: group rows with equal ORDER BY values (can surprise you!)
```

---

## Common Table Expressions (CTEs)

```sql
-- Basic CTE
WITH cte_name AS (
    SELECT ...
)
SELECT * FROM cte_name;

-- Multiple CTEs (comma-separated)
WITH
    step1 AS (SELECT ...),
    step2 AS (SELECT ... FROM step1),
    step3 AS (SELECT ... FROM step2)
SELECT * FROM step3;

-- Recursive CTE
WITH RECURSIVE tree AS (
    -- Anchor: base case
    SELECT id, parent_id, name, 1 AS depth
    FROM items WHERE parent_id IS NULL

    UNION ALL

    -- Recursive: reference the CTE itself
    SELECT i.id, i.parent_id, i.name, t.depth + 1
    FROM items i INNER JOIN tree t ON i.parent_id = t.id
)
SELECT * FROM tree;

-- Materialization hints (PostgreSQL 12+)
WITH expensive_calc AS MATERIALIZED (SELECT ...)   -- force materialization
WITH simple_filter AS NOT MATERIALIZED (SELECT ...) -- force inlining
```

---

## Aggregation

```sql
-- Standard aggregates
COUNT(*), COUNT(col), COUNT(DISTINCT col)
SUM(col), AVG(col), MIN(col), MAX(col)
STDDEV(col), VARIANCE(col)
STRING_AGG(col, ', ' ORDER BY col)      -- concatenate strings
ARRAY_AGG(col ORDER BY col)             -- collect into array
BOOL_OR(condition), BOOL_AND(condition)  -- logical aggregates

-- Filtered aggregates (PostgreSQL)
COUNT(*) FILTER (WHERE condition)
SUM(col) FILTER (WHERE col > 0)

-- Ordered-set aggregates
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY col)  -- median (interpolated)
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY col)  -- median (exact value)
MODE() WITHIN GROUP (ORDER BY col)                  -- most frequent value

-- GROUPING SETS
GROUP BY GROUPING SETS ((a, b), (a), (b), ())
GROUP BY ROLLUP (a, b, c)     -- = GROUPING SETS ((a,b,c),(a,b),(a),())
GROUP BY CUBE (a, b)           -- = GROUPING SETS ((a,b),(a),(b),())
```

---

## Useful PostgreSQL Functions

```sql
-- Date/Time
DATE_TRUNC('month', ts)         EXTRACT(YEAR FROM ts)
AGE(end_date, start_date)       NOW() / CURRENT_DATE / CURRENT_TIMESTAMP
TO_CHAR(ts, 'YYYY-MM-DD')      generate_series(start, end, interval)

-- String
CONCAT(a, b)  /  a || b         LOWER() / UPPER() / INITCAP()
SPLIT_PART(str, delim, n)       SUBSTRING(str FROM pattern)
LEFT(str, n) / RIGHT(str, n)    REPLACE(str, from, to)
REGEXP_REPLACE(str, pat, rep)   LENGTH(str) / TRIM(str)

-- JSON
col -> 'key'        -- get JSON element
col ->> 'key'       -- get as text
col @> '{"k":"v"}'  -- contains
col ? 'key'          -- has key
jsonb_build_object() / jsonb_agg()

-- Arrays
ARRAY[1,2,3]                    array_agg(col)
ANY(array) / ALL(array)         UNNEST(array)
array @> array / array && array  cardinality(array)

-- Conditional
COALESCE(a, b, c)               -- first non-NULL
NULLIF(a, b)                    -- NULL if a = b
GREATEST(a, b, c)               -- max of values
LEAST(a, b, c)                  -- min of values
```

---

## Performance Tips

1. **Use EXPLAIN ANALYZE** to see actual execution plans
2. **Avoid functions on indexed columns** in WHERE (not sargable)
3. **Use EXISTS instead of IN** for correlated checks
4. **Aggregate before joining** when possible (reduces rows)
5. **Select only needed columns** (enables covering index scans)
6. **Use partial indexes** for common query patterns
7. **ANALYZE tables** after bulk loads to update statistics
8. **Use LIMIT** with ORDER BY for top-N queries
9. **Consider materialized views** for expensive, frequently-run queries
10. **Batch operations** instead of row-by-row processing

