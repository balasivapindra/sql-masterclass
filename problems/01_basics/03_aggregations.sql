-- ============================================
-- Problem 3: Aggregations
-- Difficulty: Easy
-- Topics: GROUP BY, HAVING, COUNT, SUM, AVG, MIN, MAX
-- ============================================

-- PROBLEM 3a:
-- Calculate monthly revenue for each year-month combination.
-- Only include months with revenue exceeding $5,000.
-- Show the month, total revenue, order count, and average order value.

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, status, total_amount, ...)

-- HINT:
-- Use DATE_TRUNC to group by month. HAVING filters aggregated results.

-- SOLUTION:
SELECT
    DATE_TRUNC('month', order_date)::date AS month,
    COUNT(*)                              AS order_count,
    SUM(total_amount)                     AS total_revenue,
    ROUND(AVG(total_amount), 2)           AS avg_order_value,
    MIN(total_amount)                     AS min_order,
    MAX(total_amount)                     AS max_order
FROM orders
WHERE status NOT IN ('cancelled', 'returned')
GROUP BY DATE_TRUNC('month', order_date)
HAVING SUM(total_amount) > 5000
ORDER BY month;

-- EXPLANATION:
-- DATE_TRUNC('month', ...) truncates timestamps to the first of each month.
-- WHERE filters rows BEFORE aggregation; HAVING filters AFTER aggregation.
-- We exclude cancelled/returned orders from revenue calculations.
-- The ::date cast makes the output cleaner (removes time component).


-- ============================================

-- PROBLEM 3b:
-- Find the top 5 customers by total spending. Include their order count,
-- average order value, and the date of their first and last orders.

-- HINT:
-- GROUP BY customer, aggregate order data, ORDER BY total DESC, LIMIT 5.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer_name,
    COUNT(o.order_id)                  AS total_orders,
    SUM(o.total_amount)                AS total_spent,
    ROUND(AVG(o.total_amount), 2)      AS avg_order_value,
    MIN(o.order_date)::date            AS first_order,
    MAX(o.order_date)::date            AS last_order
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
WHERE o.status = 'delivered'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_spent DESC
LIMIT 5;

-- EXPLANATION:
-- We join customers to orders and aggregate per customer.
-- Including customer_id in GROUP BY is important for correctness (two customers
-- could have the same name). LIMIT restricts to the top 5.


-- ============================================

-- PROBLEM 3c:
-- For each product category, calculate:
-- - Number of products
-- - Total stock value (price * stock_quantity)
-- - Average profit margin percentage ((price - cost) / price * 100)
-- Only include categories with more than 3 products.

-- HINT:
-- Join products to categories. Compute margin inline within the AVG.

-- SOLUTION:
SELECT
    cat.name AS category,
    COUNT(p.product_id)                                       AS product_count,
    SUM(p.price * p.stock_quantity)                           AS total_stock_value,
    ROUND(AVG((p.price - p.cost) / p.price * 100), 1)        AS avg_margin_pct,
    ROUND(MIN((p.price - p.cost) / p.price * 100), 1)        AS min_margin_pct,
    ROUND(MAX((p.price - p.cost) / p.price * 100), 1)        AS max_margin_pct
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE p.is_active = TRUE
  AND p.price > 0  -- avoid division by zero
GROUP BY cat.category_id, cat.name
HAVING COUNT(p.product_id) > 3
ORDER BY total_stock_value DESC;

-- EXPLANATION:
-- Profit margin = (revenue - cost) / revenue * 100.
-- We guard against division by zero with the WHERE p.price > 0 condition.
-- HAVING filters groups after aggregation, keeping only categories with 4+ products.
