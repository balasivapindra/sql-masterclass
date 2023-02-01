-- ============================================
-- Problem 19: Multiple CTEs
-- Difficulty: Medium
-- Topics: Chaining CTEs, CTE reuse, complex multi-step analysis
-- ============================================

-- PROBLEM 19a:
-- Build an executive dashboard query that produces:
-- 1. Current month metrics (revenue, orders, customers)
-- 2. Prior month metrics for comparison
-- 3. Year-over-year comparison
-- 4. Top 5 products this month

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, total_amount, status, ...)
-- order_items(item_id, order_id, product_id, quantity, unit_price, ...)
-- products(product_id, name, ...)

-- HINT:
-- Use multiple CTEs where later CTEs reference earlier ones.

-- SOLUTION:
WITH current_month AS (
    SELECT
        DATE_TRUNC('month', MAX(order_date))::date AS period_start,
        (DATE_TRUNC('month', MAX(order_date)) + INTERVAL '1 month - 1 day')::date AS period_end
    FROM orders
),
month_metrics AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::date AS month,
        COUNT(DISTINCT o.order_id) AS orders,
        COUNT(DISTINCT o.customer_id) AS unique_customers,
        SUM(o.total_amount) AS revenue,
        AVG(o.total_amount) AS aov
    FROM orders o
    WHERE o.status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', o.order_date)
),
current_vs_prior AS (
    SELECT
        cm.month AS current_month,
        cm.orders AS current_orders,
        cm.revenue AS current_revenue,
        cm.unique_customers AS current_customers,
        cm.aov AS current_aov,
        pm.orders AS prior_month_orders,
        pm.revenue AS prior_month_revenue,
        yoy.orders AS yoy_orders,
        yoy.revenue AS yoy_revenue,
        ROUND((cm.revenue - pm.revenue) / NULLIF(pm.revenue, 0) * 100, 1) AS mom_growth,
        ROUND((cm.revenue - yoy.revenue) / NULLIF(yoy.revenue, 0) * 100, 1) AS yoy_growth
    FROM month_metrics cm
    LEFT JOIN month_metrics pm ON pm.month = cm.month - INTERVAL '1 month'
    LEFT JOIN month_metrics yoy ON yoy.month = cm.month - INTERVAL '1 year'
    INNER JOIN current_month curr ON cm.month = curr.period_start
),
top_products AS (
    SELECT
        p.name AS product,
        SUM(oi.quantity) AS units_sold,
        SUM(oi.quantity * oi.unit_price) AS product_revenue,
        ROW_NUMBER() OVER (ORDER BY SUM(oi.quantity * oi.unit_price) DESC) AS rank
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    INNER JOIN current_month cm ON DATE_TRUNC('month', o.order_date)::date = cm.period_start
    WHERE o.status NOT IN ('cancelled', 'returned')
    GROUP BY p.product_id, p.name
)
-- Dashboard output
SELECT 'Summary' AS section,
       current_month::text AS metric,
       current_revenue::text AS value,
       mom_growth || '%' AS change
FROM current_vs_prior
UNION ALL
SELECT 'Top Product',
       product,
       ROUND(product_revenue, 2)::text,
       units_sold || ' units'
FROM top_products
WHERE rank <= 5
ORDER BY section, metric;

-- EXPLANATION:
-- 5 CTEs build on each other like a pipeline:
-- current_month -> month_metrics -> current_vs_prior -> top_products -> final SELECT
-- This is how real analytics dashboards are built in SQL.
-- Each CTE is independently testable and has a clear purpose.
-- UNION ALL combines the summary row with top products into one result.


-- ============================================

-- PROBLEM 19b:
-- Analyze the customer funnel: signup -> first session -> first order -> repeat order.
-- How many customers reach each stage?

-- HINT:
-- Each CTE computes a stage; later stages filter from previous stages.

-- SOLUTION:
WITH stage_1_signups AS (
    SELECT customer_id, signup_date
    FROM customers
),
stage_2_first_session AS (
    SELECT
        s1.customer_id,
        s1.signup_date,
        MIN(s.session_start)::date AS first_session_date
    FROM stage_1_signups s1
    INNER JOIN sessions s ON s1.customer_id = s.customer_id
    GROUP BY s1.customer_id, s1.signup_date
),
stage_3_first_order AS (
    SELECT
        s2.customer_id,
        s2.signup_date,
        s2.first_session_date,
        MIN(o.order_date)::date AS first_order_date
    FROM stage_2_first_session s2
    INNER JOIN orders o ON s2.customer_id = o.customer_id
                       AND o.status NOT IN ('cancelled')
    GROUP BY s2.customer_id, s2.signup_date, s2.first_session_date
),
stage_4_repeat AS (
    SELECT
        s3.customer_id,
        s3.signup_date,
        s3.first_session_date,
        s3.first_order_date,
        MIN(o.order_date) FILTER (WHERE o.order_date > s3.first_order_date)::date AS second_order_date
    FROM stage_3_first_order s3
    INNER JOIN orders o ON s3.customer_id = o.customer_id
                       AND o.status NOT IN ('cancelled')
    GROUP BY s3.customer_id, s3.signup_date, s3.first_session_date, s3.first_order_date
    HAVING COUNT(o.order_id) FILTER (WHERE o.order_date > s3.first_order_date) > 0
)
SELECT
    'Stage 1: Signup' AS stage,
    COUNT(*) AS customers,
    100.0 AS pct_of_signups,
    NULL::numeric AS pct_of_previous
FROM stage_1_signups
UNION ALL
SELECT 'Stage 2: First Session',
    COUNT(*),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_1_signups), 1),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_1_signups), 1)
FROM stage_2_first_session
UNION ALL
SELECT 'Stage 3: First Order',
    COUNT(*),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_1_signups), 1),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_2_first_session), 1)
FROM stage_3_first_order
UNION ALL
SELECT 'Stage 4: Repeat Order',
    COUNT(*),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_1_signups), 1),
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stage_3_first_order), 1)
FROM stage_4_repeat
ORDER BY stage;

-- EXPLANATION:
-- Each CTE represents a funnel stage, building on the previous stage.
-- INNER JOINs naturally filter: only customers who completed the prior stage
-- can appear in the next stage.
-- The final UNION ALL creates the classic funnel table with:
--   pct_of_signups: overall conversion from the top of funnel
--   pct_of_previous: conversion rate between consecutive stages
-- This is the most common analytics query in product/growth teams.
