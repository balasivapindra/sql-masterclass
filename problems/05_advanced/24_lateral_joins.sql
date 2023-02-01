-- ============================================
-- Problem 24: LATERAL Joins
-- Difficulty: Hard
-- Topics: LATERAL, top-N per group, correlated subqueries in FROM
-- ============================================

-- PROBLEM 24a:
-- For each customer, find their 3 most recent orders with details.
-- This is the classic "top-N per group" problem.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, ...)
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- LATERAL allows a subquery in FROM to reference columns from preceding tables.
-- Think of it as a "for each row" correlated subquery in the FROM clause.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    c.tier,
    recent.order_id,
    recent.order_date::date,
    recent.total_amount,
    recent.status,
    recent.order_rank
FROM customers c
INNER JOIN LATERAL (
    SELECT
        o.order_id,
        o.order_date,
        o.total_amount,
        o.status,
        ROW_NUMBER() OVER (ORDER BY o.order_date DESC) AS order_rank
    FROM orders o
    WHERE o.customer_id = c.customer_id  -- reference to outer query!
    ORDER BY o.order_date DESC
    LIMIT 3
) recent ON TRUE
ORDER BY customer, recent.order_rank;

-- EXPLANATION:
-- LATERAL allows the subquery to reference c.customer_id from the outer FROM.
-- For each customer, it runs the subquery and returns up to 3 rows.
-- INNER JOIN LATERAL: only customers with matching orders appear.
-- LEFT JOIN LATERAL ... ON TRUE: all customers appear (NULL if no orders).
-- This is more efficient than ROW_NUMBER + filter for top-N per group
-- because the LIMIT is pushed inside the subquery (optimizer can use index).
-- Performance: with an index on orders(customer_id, order_date DESC),
-- this does an index scan per customer instead of scanning all orders.


-- ============================================

-- PROBLEM 24b:
-- For each product, find the nearest (in price) 2 products in the
-- same category. This is useful for "similar products" recommendations.

-- HINT:
-- LATERAL with ORDER BY ABS(price difference) and LIMIT 2.

-- SOLUTION:
SELECT
    p.name AS product,
    p.price,
    cat.name AS category,
    similar.name AS similar_product,
    similar.price AS similar_price,
    similar.price_diff
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
CROSS JOIN LATERAL (
    SELECT
        p2.name,
        p2.price,
        ABS(p2.price - p.price) AS price_diff
    FROM products p2
    WHERE p2.category_id = p.category_id
      AND p2.product_id != p.product_id  -- exclude self
    ORDER BY ABS(p2.price - p.price)
    LIMIT 2
) similar
WHERE p.is_active = TRUE
ORDER BY cat.name, p.price, similar.price_diff;

-- EXPLANATION:
-- CROSS JOIN LATERAL ... is equivalent to INNER JOIN LATERAL ... ON TRUE.
-- For each product, we find the 2 closest-priced products in the same category.
-- ABS(price difference) gives distance regardless of direction.
-- This pattern is powerful for:
--   1. Recommendation engines (similar items)
--   2. Nearest-neighbor searches
--   3. Any "find related rows" scenario


-- ============================================

-- PROBLEM 24c:
-- For each month, compute a running "best month so far" that includes
-- the actual month details (not just the max value).

-- HINT:
-- LATERAL can reference the window and fetch the row with the max value.

-- SOLUTION:
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::date AS month,
        SUM(total_amount) AS revenue,
        COUNT(*) AS order_count
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    mr.month,
    mr.revenue,
    mr.order_count,
    best.month AS best_month_so_far,
    best.revenue AS best_revenue_so_far,
    ROUND(mr.revenue / NULLIF(best.revenue, 0) * 100, 1) AS pct_of_best
FROM monthly_revenue mr
CROSS JOIN LATERAL (
    SELECT month, revenue
    FROM monthly_revenue mr2
    WHERE mr2.month <= mr.month
    ORDER BY mr2.revenue DESC
    LIMIT 1
) best
ORDER BY mr.month;

-- EXPLANATION:
-- For each month, the LATERAL subquery looks at all months up to (and including)
-- the current month and finds the one with the highest revenue.
-- This is hard to do with just window functions because FIRST_VALUE/MAX only
-- give you the value, not the corresponding month.
-- LATERAL lets you "peek" into the row that has the max value.
-- The mr2.month <= mr.month condition creates the "up to this point" boundary.
