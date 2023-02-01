-- ============================================
-- Problem 49: Data Quality Checks
-- Difficulty: Medium
-- Topics: Data validation, integrity checks, profiling
-- ============================================

-- PROBLEM:
-- Build a comprehensive data quality framework that checks:
-- 1. Completeness (NULL rates)
-- 2. Consistency (referential integrity)
-- 3. Validity (values within expected ranges)
-- 4. Timeliness (data freshness)
-- 5. Uniqueness (duplicate detection)

-- SCHEMA REFERENCE:
-- All tables in the database

-- HINT:
-- Use UNION ALL to combine checks from different tables into one report.

-- SOLUTION:

-- Unified data quality report
WITH dq_checks AS (
    -- Check 1: NULL rates for critical columns
    SELECT
        'Completeness' AS check_category,
        'orders.customer_id' AS check_target,
        'NULL customer_id in orders' AS check_description,
        COUNT(*) FILTER (WHERE customer_id IS NULL) AS issues_found,
        COUNT(*) AS total_rows,
        CASE WHEN COUNT(*) FILTER (WHERE customer_id IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END AS status
    FROM orders

    UNION ALL

    SELECT 'Completeness', 'customers.email', 'NULL email in customers',
        COUNT(*) FILTER (WHERE email IS NULL), COUNT(*),
        CASE WHEN COUNT(*) FILTER (WHERE email IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM customers

    UNION ALL

    -- Check 2: Referential integrity
    SELECT 'Consistency', 'orders.customer_id', 'Orders with invalid customer_id',
        COUNT(*), (SELECT COUNT(*) FROM orders),
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM orders o
    WHERE NOT EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = o.customer_id)

    UNION ALL

    SELECT 'Consistency', 'order_items.product_id', 'Order items with invalid product_id',
        COUNT(*), (SELECT COUNT(*) FROM order_items),
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM order_items oi
    WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.product_id = oi.product_id)

    UNION ALL

    -- Check 3: Value range validity
    SELECT 'Validity', 'orders.total_amount', 'Orders with negative total_amount',
        COUNT(*) FILTER (WHERE total_amount < 0), COUNT(*),
        CASE WHEN COUNT(*) FILTER (WHERE total_amount < 0) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM orders

    UNION ALL

    SELECT 'Validity', 'products.price', 'Products where cost > price (negative margin)',
        COUNT(*) FILTER (WHERE cost > price), COUNT(*),
        CASE WHEN COUNT(*) FILTER (WHERE cost > price) = 0 THEN 'PASS' ELSE 'WARN' END
    FROM products

    UNION ALL

    SELECT 'Validity', 'orders.order_date', 'Orders with future dates',
        COUNT(*) FILTER (WHERE order_date > NOW()), COUNT(*),
        CASE WHEN COUNT(*) FILTER (WHERE order_date > NOW()) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM orders

    UNION ALL

    -- Check 4: Data freshness
    SELECT 'Timeliness', 'orders', 'Last order more than 24 hours ago',
        CASE WHEN MAX(order_date) < NOW() - INTERVAL '24 hours' THEN 1 ELSE 0 END,
        1,
        CASE WHEN MAX(order_date) >= NOW() - INTERVAL '24 hours' THEN 'PASS' ELSE 'WARN' END
    FROM orders

    UNION ALL

    -- Check 5: Duplicate detection
    SELECT 'Uniqueness', 'customers.email', 'Duplicate email addresses',
        COUNT(*) - COUNT(DISTINCT email), COUNT(*),
        CASE WHEN COUNT(*) = COUNT(DISTINCT email) THEN 'PASS' ELSE 'FAIL' END
    FROM customers

    UNION ALL

    -- Check 6: Orphaned records
    SELECT 'Consistency', 'order_items', 'Order items without parent order',
        COUNT(*), (SELECT COUNT(*) FROM order_items),
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END
    FROM order_items oi
    WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = oi.order_id)
)
SELECT
    check_category,
    check_target,
    check_description,
    issues_found,
    total_rows,
    CASE WHEN total_rows > 0
        THEN ROUND(issues_found * 100.0 / total_rows, 2) || '%'
        ELSE '0%'
    END AS issue_rate,
    status
FROM dq_checks
ORDER BY
    CASE status WHEN 'FAIL' THEN 1 WHEN 'WARN' THEN 2 ELSE 3 END,
    check_category;

-- EXPLANATION:
-- Data quality is organized into 5 dimensions:
--   Completeness: are required fields populated?
--   Consistency: do foreign keys reference valid records?
--   Validity: are values within expected ranges?
--   Timeliness: is data fresh enough for our use case?
--   Uniqueness: are there unexpected duplicates?
-- UNION ALL combines all checks into a single results table.
-- This query should be scheduled to run daily/hourly as a monitoring pipeline.
-- Status: PASS (all good), WARN (needs attention), FAIL (requires immediate fix).
-- In production, pipe these results into a monitoring tool (PagerDuty, Slack, etc.).
