-- ============================================
-- Problem 18: Basic CTEs
-- Difficulty: Medium
-- Topics: WITH clause, CTE readability, step-by-step queries
-- ============================================

-- PROBLEM 18a:
-- Using CTEs, build a customer summary that shows:
-- 1. Total orders and spending per customer
-- 2. Their tier assignment based on spending (recalculated)
-- 3. Comparison to the average customer

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, tier, ...)
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- Break the problem into logical steps: aggregate, classify, compare.

-- SOLUTION:
WITH customer_metrics AS (
    -- Step 1: Aggregate order data per customer
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.tier AS current_tier,
        COUNT(o.order_id) AS total_orders,
        COALESCE(SUM(o.total_amount), 0) AS total_spent,
        COALESCE(AVG(o.total_amount), 0) AS avg_order_value,
        MAX(o.order_date)::date AS last_order_date
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.tier
),
tier_thresholds AS (
    -- Step 2: Define tier boundaries based on percentiles
    SELECT
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY total_spent) AS silver_threshold,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY total_spent) AS gold_threshold,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_spent) AS platinum_threshold
    FROM customer_metrics
    WHERE total_spent > 0
),
reclassified AS (
    -- Step 3: Assign tiers based on actual spending
    SELECT
        cm.*,
        CASE
            WHEN cm.total_spent >= tt.platinum_threshold THEN 'platinum'
            WHEN cm.total_spent >= tt.gold_threshold     THEN 'gold'
            WHEN cm.total_spent >= tt.silver_threshold    THEN 'silver'
            ELSE 'standard'
        END AS calculated_tier
    FROM customer_metrics cm
    CROSS JOIN tier_thresholds tt
)
-- Step 4: Final output with comparison
SELECT
    customer_name,
    total_orders,
    ROUND(total_spent, 2) AS total_spent,
    ROUND(avg_order_value, 2) AS avg_order_value,
    last_order_date,
    current_tier,
    calculated_tier,
    CASE WHEN current_tier != calculated_tier THEN 'MISMATCH' ELSE 'OK' END AS tier_check,
    ROUND(total_spent - AVG(total_spent) OVER (), 2) AS vs_avg_customer
FROM reclassified
WHERE total_orders > 0
ORDER BY total_spent DESC;

-- EXPLANATION:
-- CTEs (Common Table Expressions) break complex queries into readable steps.
-- Each CTE is like a named, temporary view that exists only for this query.
-- Benefits of CTEs over nested subqueries:
--   1. Readability: each step has a clear name and purpose
--   2. Reusability: a CTE can be referenced multiple times
--   3. Debugging: you can run each CTE independently
-- CTEs do NOT guarantee materialization (PostgreSQL may inline them).
-- Use MATERIALIZED hint if you need the CTE to be computed once.


-- ============================================

-- PROBLEM 18b:
-- Build a product profitability report using CTEs.
-- Show revenue, cost of goods sold, gross profit, and margin per product.

-- HINT:
-- CTE 1: calculate revenue from order_items.
-- CTE 2: calculate cost from products table.
-- Final: join and compute margins.

-- SOLUTION:
WITH product_revenue AS (
    SELECT
        oi.product_id,
        SUM(oi.quantity * oi.unit_price - oi.discount) AS gross_revenue,
        SUM(oi.quantity) AS units_sold
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY oi.product_id
),
product_costs AS (
    SELECT
        p.product_id,
        p.name,
        p.price AS list_price,
        p.cost AS unit_cost,
        cat.name AS category
    FROM products p
    INNER JOIN categories cat ON p.category_id = cat.category_id
),
profitability AS (
    SELECT
        pc.name,
        pc.category,
        pc.list_price,
        pc.unit_cost,
        COALESCE(pr.units_sold, 0) AS units_sold,
        COALESCE(pr.gross_revenue, 0) AS revenue,
        COALESCE(pr.units_sold, 0) * pc.unit_cost AS total_cogs,
        COALESCE(pr.gross_revenue, 0) - COALESCE(pr.units_sold, 0) * pc.unit_cost AS gross_profit
    FROM product_costs pc
    LEFT JOIN product_revenue pr ON pc.product_id = pr.product_id
)
SELECT
    name,
    category,
    units_sold,
    ROUND(revenue, 2) AS revenue,
    ROUND(total_cogs, 2) AS cogs,
    ROUND(gross_profit, 2) AS gross_profit,
    CASE
        WHEN revenue > 0
        THEN ROUND(gross_profit / revenue * 100, 1)
        ELSE 0
    END AS gross_margin_pct,
    RANK() OVER (PARTITION BY category ORDER BY gross_profit DESC) AS profit_rank_in_category
FROM profitability
ORDER BY gross_profit DESC;

-- EXPLANATION:
-- This multi-CTE approach mirrors how a financial analyst would think about the problem:
-- 1. Get revenue numbers
-- 2. Get cost numbers
-- 3. Combine and compute margins
-- The final SELECT adds ranking within categories.
-- In production, this might be a materialized view that refreshes hourly.

