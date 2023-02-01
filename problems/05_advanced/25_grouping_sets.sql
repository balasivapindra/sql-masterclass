-- ============================================
-- Problem 25: GROUPING SETS, CUBE, ROLLUP
-- Difficulty: Hard
-- Topics: GROUPING SETS, CUBE, ROLLUP, multi-level aggregation
-- ============================================

-- PROBLEM 25a:
-- Create a sales report that shows revenue at multiple levels:
-- by category, by channel, by category+channel, and grand total.
-- All in a single query.

-- SCHEMA REFERENCE:
-- orders(order_id, order_date, total_amount, channel, status, ...)
-- order_items(item_id, order_id, product_id, quantity, unit_price, ...)
-- products(product_id, name, category_id, ...)
-- categories(category_id, name, ...)

-- HINT:
-- GROUPING SETS defines multiple GROUP BY combinations in one query.

-- SOLUTION:
SELECT
    COALESCE(cat.name, '** ALL CATEGORIES **') AS category,
    COALESCE(o.channel, '** ALL CHANNELS **') AS channel,
    COUNT(DISTINCT o.order_id) AS order_count,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue,
    ROUND(AVG(oi.quantity * oi.unit_price), 2) AS avg_item_value,
    -- GROUPING() returns 1 if the column is aggregated (rolled up), 0 if not
    GROUPING(cat.name) AS is_category_total,
    GROUPING(o.channel) AS is_channel_total
FROM order_items oi
INNER JOIN orders o ON oi.order_id = o.order_id
INNER JOIN products p ON oi.product_id = p.product_id
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE o.status = 'delivered'
GROUP BY GROUPING SETS (
    (cat.name, o.channel),  -- category + channel detail
    (cat.name),             -- category subtotal
    (o.channel),            -- channel subtotal
    ()                      -- grand total
)
ORDER BY
    GROUPING(cat.name),
    GROUPING(o.channel),
    category,
    channel;

-- EXPLANATION:
-- GROUPING SETS produces multiple aggregation levels in ONE pass over the data.
-- Without it, you'd need 4 separate queries with UNION ALL.
-- Each tuple in GROUPING SETS defines a GROUP BY combination:
--   (cat.name, o.channel): detail level
--   (cat.name): subtotal per category (channel is NULL/aggregated)
--   (o.channel): subtotal per channel (category is NULL/aggregated)
--   (): grand total (everything aggregated)
-- GROUPING(col) distinguishes real NULLs from "this is a subtotal" NULLs.


-- ============================================

-- PROBLEM 25b:
-- Use ROLLUP for a hierarchical report: Year > Quarter > Month revenue
-- with automatic subtotals at each level.

-- HINT:
-- ROLLUP(a, b, c) = GROUPING SETS ((a,b,c), (a,b), (a), ())

-- SOLUTION:
SELECT
    COALESCE(EXTRACT(YEAR FROM order_date)::text, 'TOTAL') AS year,
    COALESCE('Q' || EXTRACT(QUARTER FROM order_date)::text, 'Year Total') AS quarter,
    COALESCE(TO_CHAR(order_date, 'Month'), 'Quarter Total') AS month,
    COUNT(*) AS orders,
    ROUND(SUM(total_amount), 2) AS revenue,
    ROUND(AVG(total_amount), 2) AS aov,
    GROUPING(EXTRACT(YEAR FROM order_date),
             EXTRACT(QUARTER FROM order_date),
             TO_CHAR(order_date, 'Month')) AS grouping_level
FROM orders
WHERE status NOT IN ('cancelled', 'returned')
GROUP BY ROLLUP (
    EXTRACT(YEAR FROM order_date),
    EXTRACT(QUARTER FROM order_date),
    TO_CHAR(order_date, 'Month')
)
ORDER BY
    EXTRACT(YEAR FROM order_date) NULLS LAST,
    EXTRACT(QUARTER FROM order_date) NULLS LAST,
    TO_CHAR(order_date, 'Month') NULLS LAST;

-- EXPLANATION:
-- ROLLUP creates a hierarchy of subtotals:
--   Level 0: Year + Quarter + Month (detail)
--   Level 1: Year + Quarter (quarterly subtotal)
--   Level 2: Year (annual subtotal)
--   Level 3: Grand total
-- This is equivalent to GROUPING SETS ((y,q,m), (y,q), (y), ())
-- Perfect for financial reports with drill-down capabilities.


-- ============================================

-- PROBLEM 25c:
-- Use CUBE for a complete cross-tabulation: show every possible
-- combination of department and job title with salary statistics.

-- HINT:
-- CUBE(a, b) = GROUPING SETS ((a,b), (a), (b), ())

-- SOLUTION:
SELECT
    COALESCE(d.name, '== All Departments ==') AS department,
    COALESCE(e.job_title, '== All Titles ==') AS job_title,
    COUNT(*) AS employee_count,
    ROUND(AVG(e.salary), 0) AS avg_salary,
    MIN(e.salary) AS min_salary,
    MAX(e.salary) AS max_salary,
    ROUND(SUM(e.salary), 0) AS total_salary_cost,
    CASE GROUPING(d.name, e.job_title)
        WHEN 0 THEN 'Detail'
        WHEN 1 THEN 'Dept Subtotal'
        WHEN 2 THEN 'Title Subtotal'
        WHEN 3 THEN 'Grand Total'
    END AS row_type
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
GROUP BY CUBE (d.name, e.job_title)
ORDER BY
    GROUPING(d.name, e.job_title),
    department,
    job_title;

-- EXPLANATION:
-- CUBE generates ALL possible combinations of the grouped columns:
--   (department, job_title): every dept + title combination
--   (department): subtotal per department
--   (job_title): subtotal per job title
--   (): grand total
-- For 2 dimensions, CUBE gives 4 grouping levels (2^2).
-- For 3 dimensions, CUBE gives 8 levels (2^3).
-- CUBE is more comprehensive than ROLLUP (which only does hierarchical subtotals).
-- GROUPING returns a bitmask that identifies which columns are aggregated.
