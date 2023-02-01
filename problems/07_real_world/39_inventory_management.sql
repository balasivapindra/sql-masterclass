-- ============================================
-- Problem 39: Inventory Management
-- Difficulty: Hard
-- Topics: Stock levels, reorder points, ABC analysis, turnover
-- ============================================

-- PROBLEM:
-- Build an inventory management system that identifies:
-- 1. Products that need reordering (below safety stock)
-- 2. ABC analysis (classify products by revenue importance)
-- 3. Inventory turnover ratio
-- 4. Dead stock (products not sold in 90+ days)

-- SCHEMA REFERENCE:
-- products(product_id, name, price, cost, stock_quantity, ...)
-- order_items(item_id, order_id, product_id, quantity, unit_price, ...)
-- orders(order_id, order_date, status, ...)
-- inventory_logs(log_id, product_id, change_type, quantity_change, logged_at, ...)

-- HINT:
-- ABC analysis: A = top 80% revenue, B = next 15%, C = bottom 5%.
-- Turnover ratio = COGS / Average Inventory Value.

-- SOLUTION:

WITH product_sales AS (
    SELECT
        p.product_id,
        p.name,
        p.price,
        p.cost,
        p.stock_quantity AS current_stock,
        p.stock_quantity * p.cost AS stock_value,
        COALESCE(SUM(oi.quantity), 0) AS total_units_sold,
        COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_revenue,
        COALESCE(SUM(oi.quantity * p.cost), 0) AS total_cogs,
        COUNT(DISTINCT o.order_id) AS order_count,
        MAX(o.order_date) AS last_sale_date,
        -- Average daily sales (last 90 days)
        COALESCE(
            SUM(oi.quantity) FILTER (
                WHERE o.order_date >= CURRENT_TIMESTAMP - INTERVAL '90 days'
            )::numeric / 90, 0
        ) AS avg_daily_sales
    FROM products p
    LEFT JOIN order_items oi ON p.product_id = oi.product_id
    LEFT JOIN orders o ON oi.order_id = o.order_id AND o.status = 'delivered'
    WHERE p.is_active = TRUE
    GROUP BY p.product_id, p.name, p.price, p.cost, p.stock_quantity
),
abc_analysis AS (
    SELECT
        *,
        SUM(total_revenue) OVER (ORDER BY total_revenue DESC) AS cumulative_revenue,
        SUM(total_revenue) OVER () AS grand_total_revenue,
        ROUND(SUM(total_revenue) OVER (ORDER BY total_revenue DESC) * 100.0 /
              NULLIF(SUM(total_revenue) OVER (), 0), 1) AS cumulative_pct
    FROM product_sales
)
SELECT
    name AS product,
    current_stock,
    ROUND(stock_value, 2) AS stock_value,
    total_units_sold,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(avg_daily_sales, 2) AS avg_daily_sales,
    -- Reorder analysis
    CASE
        WHEN avg_daily_sales > 0
        THEN ROUND(current_stock / avg_daily_sales, 0)
        ELSE NULL
    END AS days_of_stock_remaining,
    CASE
        WHEN avg_daily_sales > 0 AND current_stock < avg_daily_sales * 14
        THEN 'REORDER NOW'
        WHEN avg_daily_sales > 0 AND current_stock < avg_daily_sales * 30
        THEN 'Low Stock'
        WHEN last_sale_date < CURRENT_TIMESTAMP - INTERVAL '90 days'
        THEN 'Dead Stock'
        ELSE 'OK'
    END AS stock_status,
    -- ABC classification
    CASE
        WHEN cumulative_pct <= 80 THEN 'A (Top 80%)'
        WHEN cumulative_pct <= 95 THEN 'B (Next 15%)'
        ELSE 'C (Bottom 5%)'
    END AS abc_class,
    -- Inventory turnover
    CASE
        WHEN stock_value > 0
        THEN ROUND(total_cogs / stock_value, 2)
        ELSE 0
    END AS inventory_turnover_ratio,
    last_sale_date::date
FROM abc_analysis
ORDER BY total_revenue DESC;

-- EXPLANATION:
-- Days of stock remaining = current stock / daily sales rate.
-- Reorder point = daily sales rate * lead time (here we use 14 days as safety buffer).
-- ABC Analysis:
--   A items (top 80% of revenue): manage closely, never stock out
--   B items (next 15%): moderate attention
--   C items (bottom 5%): consider discontinuing or reducing stock
-- Inventory Turnover = COGS / Inventory Value.
--   High turnover = efficient (selling through stock quickly).
--   Low turnover = capital is tied up in unsold inventory.
-- Dead stock = products with no sales in 90+ days (cash tied up, warehouse space wasted).
