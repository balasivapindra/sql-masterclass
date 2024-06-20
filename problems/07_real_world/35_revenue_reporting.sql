-- ============================================
-- Problem 35: Revenue Reporting
-- Difficulty: Hard
-- Topics: Financial metrics, MoM/YoY growth, revenue breakdown
-- ============================================

-- PROBLEM:
-- Build a comprehensive revenue report that shows:
-- 1. Monthly revenue with MoM and YoY growth
-- 2. Revenue breakdown by channel and category
-- 3. Average order value trends
-- 4. Revenue concentration (Pareto analysis)

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, total_amount, status, channel, ...)
-- order_items(item_id, order_id, product_id, quantity, unit_price, discount, ...)
-- products(product_id, name, category_id, price, cost, ...)
-- categories(category_id, name, ...)

-- HINT:
-- Use CTEs to build the report in stages. Window functions for growth rates.
-- Pareto analysis uses cumulative percentage to find the 80/20 split.

-- SOLUTION:

-- Part 1: Monthly revenue with growth metrics
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        COUNT(*) AS orders,
        COUNT(DISTINCT customer_id) AS unique_customers,
        SUM(total_amount) AS revenue,
        SUM(total_amount - shipping_cost) AS net_revenue,
        AVG(total_amount) AS aov,
        SUM(discount_pct * total_amount / 100) AS total_discounts
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    TO_CHAR(month, 'YYYY-MM') AS month,
    orders,
    unique_customers,
    ROUND(revenue, 2) AS revenue,
    ROUND(net_revenue, 2) AS net_revenue,
    ROUND(aov, 2) AS aov,
    ROUND(revenue / NULLIF(unique_customers, 0), 2) AS revenue_per_customer,
    -- MoM growth
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY month))
        / NULLIF(LAG(revenue) OVER (ORDER BY month), 0) * 100, 1
    ) AS mom_growth_pct,
    -- YoY growth
    ROUND(
        (revenue - LAG(revenue, 12) OVER (ORDER BY month))
        / NULLIF(LAG(revenue, 12) OVER (ORDER BY month), 0) * 100, 1
    ) AS yoy_growth_pct,
    -- Running total for the year
    SUM(revenue) OVER (
        PARTITION BY EXTRACT(YEAR FROM month)
        ORDER BY month
    ) AS ytd_revenue
FROM monthly_revenue
ORDER BY month;

-- Part 2: Pareto analysis - which customers drive 80% of revenue?
WITH customer_revenue AS (
    SELECT
        customer_id,
        SUM(total_amount) AS total_revenue
    FROM orders
    WHERE status = 'delivered'
    GROUP BY customer_id
),
ranked AS (
    SELECT
        customer_id,
        total_revenue,
        SUM(total_revenue) OVER (ORDER BY total_revenue DESC) AS cumulative_revenue,
        SUM(total_revenue) OVER () AS grand_total,
        ROW_NUMBER() OVER (ORDER BY total_revenue DESC) AS customer_rank,
        COUNT(*) OVER () AS total_customers
    FROM customer_revenue
)
SELECT
    customer_rank,
    ROUND(customer_rank * 100.0 / total_customers, 1) AS pct_of_customers,
    ROUND(total_revenue, 2) AS revenue,
    ROUND(cumulative_revenue, 2) AS cumulative_revenue,
    ROUND(cumulative_revenue / grand_total * 100, 1) AS cumulative_pct,
    CASE
        WHEN cumulative_revenue / grand_total <= 0.80 THEN 'Top 80%'
        ELSE 'Long Tail'
    END AS pareto_group
FROM ranked
ORDER BY customer_rank;

-- EXPLANATION:
-- Part 1 builds a complete monthly P&L view with growth metrics.
-- LAG(revenue, 12) compares to the same month last year.
-- YTD running total resets each year via PARTITION BY year.
-- Part 2 shows the Pareto principle: typically 20% of customers drive 80% of revenue.
-- cumulative_pct tells you exactly where the 80% cutoff falls.
-- These are the two most important reports for any e-commerce business.

