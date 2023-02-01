-- ============================================
-- Problem 42: Ranking and Leaderboards
-- Difficulty: Medium
-- Topics: Dynamic rankings, tied ranks, period-over-period leaderboards
-- ============================================

-- PROBLEM:
-- Build dynamic leaderboards for products, customers, and salespeople
-- that update monthly and show rank changes.

-- SCHEMA REFERENCE:
-- products, order_items, orders, customers, employees

-- HINT:
-- Use window functions for ranking, then LAG to show rank changes.

-- SOLUTION:

WITH monthly_product_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::date AS month,
        p.product_id,
        p.name AS product,
        SUM(oi.quantity) AS units_sold,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    WHERE o.status = 'delivered'
    GROUP BY DATE_TRUNC('month', o.order_date), p.product_id, p.name
),
ranked AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS current_rank,
        LAG(DENSE_RANK() OVER (PARTITION BY month ORDER BY revenue DESC))
            OVER (PARTITION BY product_id ORDER BY month) AS prev_rank
    FROM monthly_product_sales
)
SELECT
    TO_CHAR(month, 'YYYY-MM') AS month,
    current_rank AS rank,
    product,
    units_sold,
    ROUND(revenue, 2) AS revenue,
    prev_rank AS previous_rank,
    CASE
        WHEN prev_rank IS NULL THEN 'NEW'
        WHEN current_rank < prev_rank THEN 'UP ' || (prev_rank - current_rank)
        WHEN current_rank > prev_rank THEN 'DOWN ' || (current_rank - prev_rank)
        ELSE 'SAME'
    END AS rank_change,
    -- Streak: consecutive months in top 5
    CASE WHEN current_rank <= 5 THEN 'Top 5' ELSE '' END AS top5_flag
FROM ranked
WHERE current_rank <= 10
ORDER BY month DESC, current_rank;

-- EXPLANATION:
-- Monthly ranking uses DENSE_RANK partitioned by month.
-- LAG(rank) OVER (PARTITION BY product ORDER BY month) gets last month's rank.
-- Rank change shows movement: "UP 3" means improved by 3 positions.
-- NEW = product wasn't in the leaderboard last month.
-- This pattern works for any leaderboard: products, customers, employees, etc.
