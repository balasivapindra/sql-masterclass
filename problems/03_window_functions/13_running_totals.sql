-- ============================================
-- Problem 13: Running Totals
-- Difficulty: Medium
-- Topics: SUM OVER, cumulative aggregations, frame specifications
-- ============================================

-- PROBLEM 13a:
-- Calculate the running total of revenue by day. Show each day's revenue,
-- the cumulative total, and the percentage of the grand total reached.

-- SCHEMA REFERENCE:
-- orders(order_id, order_date, total_amount, status, ...)

-- HINT:
-- SUM(column) OVER (ORDER BY ...) creates a running total.
-- The default frame is RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW.

-- SOLUTION:
WITH daily_revenue AS (
    SELECT
        order_date::date AS order_day,
        SUM(total_amount) AS daily_total,
        COUNT(*) AS daily_orders
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY order_date::date
)
SELECT
    order_day,
    daily_total,
    daily_orders,
    SUM(daily_total) OVER (ORDER BY order_day) AS running_total,
    SUM(daily_orders) OVER (ORDER BY order_day) AS running_order_count,
    ROUND(
        SUM(daily_total) OVER (ORDER BY order_day)
        / SUM(daily_total) OVER ()  -- grand total (no ORDER BY = entire window)
        * 100, 2
    ) AS pct_of_total
FROM daily_revenue
ORDER BY order_day;

-- EXPLANATION:
-- SUM() OVER (ORDER BY x): running/cumulative sum, adding each row's value.
-- SUM() OVER (): grand total across all rows (no ordering = no frame = everything).
-- The default frame with ORDER BY is: RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW.
-- This means "sum from the first row up to the current row."
-- Running totals are fundamental for cumulative analysis, budget tracking, and KPIs.


-- ============================================

-- PROBLEM 13b:
-- Show each customer's order with a running total of their spending.
-- Also show what percentage of their eventual total each order represents.

-- HINT:
-- PARTITION BY customer_id creates per-customer running totals.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    o.order_date::date,
    o.total_amount,
    SUM(o.total_amount) OVER (
        PARTITION BY o.customer_id
        ORDER BY o.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS customer_running_total,
    SUM(o.total_amount) OVER (
        PARTITION BY o.customer_id
    ) AS customer_grand_total,
    ROUND(
        SUM(o.total_amount) OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )
        / NULLIF(SUM(o.total_amount) OVER (PARTITION BY o.customer_id), 0)
        * 100, 1
    ) AS pct_of_customer_total,
    ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS order_num,
    COUNT(*) OVER (PARTITION BY o.customer_id) AS total_orders
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE o.status = 'delivered'
ORDER BY customer, o.order_date;

-- EXPLANATION:
-- ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW is the explicit frame.
-- This is the default with ORDER BY, but being explicit is good practice.
-- ROWS vs RANGE: ROWS counts physical rows; RANGE groups rows with equal ORDER BY values.
-- For running totals, ROWS is usually more predictable.
-- The pct_of_customer_total shows how spending accumulates over time per customer.


-- ============================================

-- PROBLEM 13c:
-- Calculate a running total of inventory changes for each product.
-- Show the stock level after each change event.

-- HINT:
-- Running SUM of quantity_change gives the net stock at each point.

-- SOLUTION:
SELECT
    p.name AS product,
    il.logged_at::date AS log_date,
    il.change_type,
    il.quantity_change,
    il.notes,
    SUM(il.quantity_change) OVER (
        PARTITION BY il.product_id
        ORDER BY il.logged_at
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_stock_level,
    -- Show if stock ever went negative (data quality issue)
    CASE
        WHEN SUM(il.quantity_change) OVER (
            PARTITION BY il.product_id
            ORDER BY il.logged_at
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) < 0 THEN 'WARNING: Negative Stock'
        WHEN SUM(il.quantity_change) OVER (
            PARTITION BY il.product_id
            ORDER BY il.logged_at
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) < 10 THEN 'Low Stock Alert'
        ELSE 'OK'
    END AS stock_status
FROM inventory_logs il
INNER JOIN products p ON il.product_id = p.product_id
WHERE p.product_id IN (1, 6, 11)  -- sample 3 products
ORDER BY p.name, il.logged_at;

-- EXPLANATION:
-- Running SUM of quantity_change reconstructs the stock level at each point in time.
-- Restocks are positive, sales are negative, returns are positive, adjustments vary.
-- This is the event-sourcing approach to inventory: the "truth" is the log of changes.
-- The CASE flags anomalies (negative stock suggests a data integrity issue).
