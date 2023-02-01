-- ============================================
-- Problem 8: CASE Expressions
-- Difficulty: Medium
-- Topics: Simple CASE, searched CASE, CASE in aggregation, conditional logic
-- ============================================

-- PROBLEM 8a:
-- Classify each product into price tiers and count products in each tier:
-- 'Budget' (< $50), 'Mid-Range' ($50-$200), 'Premium' ($200-$500), 'Luxury' (> $500).
-- Show the tier, product count, and average margin percentage.

-- SCHEMA REFERENCE:
-- products(product_id, name, price, cost, stock_quantity, is_active, ...)

-- HINT:
-- Use searched CASE (CASE WHEN condition THEN ...).
-- Group by the CASE expression.

-- SOLUTION:
SELECT
    CASE
        WHEN price < 50          THEN 'Budget'
        WHEN price BETWEEN 50 AND 200  THEN 'Mid-Range'
        WHEN price BETWEEN 201 AND 500 THEN 'Premium'
        ELSE 'Luxury'
    END AS price_tier,
    COUNT(*) AS product_count,
    ROUND(AVG((price - cost) / NULLIF(price, 0) * 100), 1) AS avg_margin_pct,
    ROUND(AVG(price), 2) AS avg_price,
    SUM(stock_quantity) AS total_stock
FROM products
WHERE is_active = TRUE
GROUP BY
    CASE
        WHEN price < 50          THEN 'Budget'
        WHEN price BETWEEN 50 AND 200  THEN 'Mid-Range'
        WHEN price BETWEEN 201 AND 500 THEN 'Premium'
        ELSE 'Luxury'
    END
ORDER BY
    CASE
        WHEN price_tier = 'Budget'    THEN 1
        WHEN price_tier = 'Mid-Range' THEN 2
        WHEN price_tier = 'Premium'   THEN 3
        ELSE 4
    END;

-- EXPLANATION:
-- Searched CASE evaluates conditions in order and returns the first match.
-- The same CASE expression must appear in GROUP BY (PostgreSQL doesn't allow
-- grouping by alias in standard SQL, though it does support it as an extension).
-- The ORDER BY CASE provides custom sorting (not alphabetical).


-- ============================================

-- PROBLEM 8b:
-- Create a pivot-style summary: for each department, show the count of
-- employees at each salary band (< $80K, $80K-$120K, $120K-$160K, $160K+).

-- HINT:
-- Use SUM(CASE WHEN ... THEN 1 ELSE 0 END) to create pivot columns.

-- SOLUTION:
SELECT
    d.name AS department,
    COUNT(*) AS total_employees,
    SUM(CASE WHEN e.salary < 80000  THEN 1 ELSE 0 END) AS under_80k,
    SUM(CASE WHEN e.salary >= 80000  AND e.salary < 120000 THEN 1 ELSE 0 END) AS "80k_120k",
    SUM(CASE WHEN e.salary >= 120000 AND e.salary < 160000 THEN 1 ELSE 0 END) AS "120k_160k",
    SUM(CASE WHEN e.salary >= 160000 THEN 1 ELSE 0 END) AS "160k_plus"
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
GROUP BY d.department_id, d.name
ORDER BY d.name;

-- EXPLANATION:
-- This is the "conditional aggregation" pattern -- one of the most useful SQL techniques.
-- CASE inside SUM acts as a filtered counter: it adds 1 only for rows matching the condition.
-- This effectively pivots rows into columns without using PIVOT syntax.
-- PostgreSQL also supports FILTER (WHERE ...) as an alternative:
--   COUNT(*) FILTER (WHERE e.salary < 80000) AS under_80k


-- ============================================

-- PROBLEM 8c:
-- Calculate a dynamic discount for each order based on:
-- - Orders > $500: 10% discount
-- - Orders > $200: 5% discount
-- - Repeat customers (3+ orders): additional 3% discount
-- Show the original amount, discount percentage, and final amount.

-- HINT:
-- Nest CASE expressions and use a subquery for order count.

-- SOLUTION:
SELECT
    o.order_id,
    c.first_name || ' ' || c.last_name AS customer,
    o.total_amount AS original_amount,
    CASE
        WHEN o.total_amount > 500 THEN 10
        WHEN o.total_amount > 200 THEN 5
        ELSE 0
    END
    +
    CASE
        WHEN (SELECT COUNT(*) FROM orders o2
              WHERE o2.customer_id = o.customer_id
              AND o2.order_id < o.order_id) >= 3
        THEN 3
        ELSE 0
    END AS discount_pct,
    ROUND(
        o.total_amount * (1 - (
            CASE
                WHEN o.total_amount > 500 THEN 0.10
                WHEN o.total_amount > 200 THEN 0.05
                ELSE 0
            END
            +
            CASE
                WHEN (SELECT COUNT(*) FROM orders o2
                      WHERE o2.customer_id = o.customer_id
                      AND o2.order_id < o.order_id) >= 3
                THEN 0.03
                ELSE 0
            END
        )), 2
    ) AS final_amount
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE o.status = 'delivered'
ORDER BY o.total_amount DESC
LIMIT 20;

-- EXPLANATION:
-- Multiple CASE expressions can be added together for compound discounts.
-- The correlated subquery counts prior orders for the loyalty discount.
-- In production, you'd likely compute this in a CTE for readability.
