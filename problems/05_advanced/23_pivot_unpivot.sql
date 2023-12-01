-- ============================================
-- Problem 23: Pivot and Unpivot
-- Difficulty: Hard
-- Topics: CROSSTAB, conditional aggregation, VALUES for unpivot
-- ============================================

-- PROBLEM 23a:
-- Create a pivot table showing monthly revenue by sales channel.
-- Columns: month, web_revenue, mobile_revenue, in_store_revenue, phone_revenue.

-- SCHEMA REFERENCE:
-- orders(order_id, order_date, total_amount, channel, status, ...)

-- HINT:
-- Use conditional aggregation with CASE or FILTER.
-- PostgreSQL also supports tablefunc extension's crosstab().

-- SOLUTION:
SELECT
    TO_CHAR(DATE_TRUNC('month', order_date), 'YYYY-MM') AS month,
    ROUND(SUM(total_amount) FILTER (WHERE channel = 'web'), 2)      AS web_revenue,
    ROUND(SUM(total_amount) FILTER (WHERE channel = 'mobile'), 2)   AS mobile_revenue,
    ROUND(SUM(total_amount) FILTER (WHERE channel = 'in_store'), 2) AS in_store_revenue,
    ROUND(SUM(total_amount) FILTER (WHERE channel = 'phone'), 2)    AS phone_revenue,
    ROUND(SUM(total_amount), 2) AS total_revenue,
    -- Channel with highest revenue this month
    CASE GREATEST(
        COALESCE(SUM(total_amount) FILTER (WHERE channel = 'web'), 0),
        COALESCE(SUM(total_amount) FILTER (WHERE channel = 'mobile'), 0),
        COALESCE(SUM(total_amount) FILTER (WHERE channel = 'in_store'), 0),
        COALESCE(SUM(total_amount) FILTER (WHERE channel = 'phone'), 0)
    )
        WHEN SUM(total_amount) FILTER (WHERE channel = 'web')      THEN 'web'
        WHEN SUM(total_amount) FILTER (WHERE channel = 'mobile')   THEN 'mobile'
        WHEN SUM(total_amount) FILTER (WHERE channel = 'in_store') THEN 'in_store'
        ELSE 'phone'
    END AS top_channel
FROM orders
WHERE status NOT IN ('cancelled', 'returned')
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month;

-- EXPLANATION:
-- FILTER (WHERE ...) is PostgreSQL's clean syntax for conditional aggregation.
-- Equivalent to: SUM(CASE WHEN channel = 'web' THEN total_amount ELSE 0 END)
-- This pivot transforms rows (one per channel-month) into columns (one per channel).
-- GREATEST finds the maximum value among multiple expressions.


-- ============================================

-- PROBLEM 23b:
-- Unpivot: take the employee table and convert salary, department_id
-- into rows (key-value format). This is useful for EAV patterns.

-- HINT:
-- Use CROSS JOIN with VALUES to unpivot, or use UNNEST with arrays.

-- SOLUTION:
SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee,
    kv.attribute_name,
    kv.attribute_value
FROM employees e
CROSS JOIN LATERAL (
    VALUES
        ('salary',        e.salary::text),
        ('department_id', e.department_id::text),
        ('job_title',     e.job_title),
        ('hire_date',     e.hire_date::text),
        ('is_active',     e.is_active::text)
) AS kv(attribute_name, attribute_value)
WHERE e.employee_id <= 5  -- sample for readability
ORDER BY e.employee_id, kv.attribute_name;

-- EXPLANATION:
-- Unpivoting converts columns into rows (the reverse of pivot).
-- CROSS JOIN LATERAL with VALUES generates one row per attribute.
-- Each employee gets 5 rows (one per attribute).
-- This is useful for:
--   1. Flexible schemas (Entity-Attribute-Value / EAV pattern)
--   2. Feeding data to visualization tools that expect long format
--   3. Comparing different metrics across entities
-- All values must be cast to a common type (text).


-- ============================================

-- PROBLEM 23c:
-- Create a dynamic monthly comparison grid: show this month's revenue
-- for each category vs the same month last year.

-- HINT:
-- Pivot months into columns using conditional aggregation.

-- SOLUTION:
WITH monthly_category_revenue AS (
    SELECT
        cat.name AS category,
        DATE_TRUNC('month', o.order_date)::date AS month,
        EXTRACT(YEAR FROM o.order_date) AS year,
        EXTRACT(MONTH FROM o.order_date) AS month_num,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    INNER JOIN products p ON oi.product_id = p.product_id
    INNER JOIN categories cat ON p.category_id = cat.category_id
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status = 'delivered'
    GROUP BY cat.name, DATE_TRUNC('month', o.order_date),
             EXTRACT(YEAR FROM o.order_date), EXTRACT(MONTH FROM o.order_date)
)
SELECT
    category,
    month_num,
    TO_CHAR(TO_DATE(month_num::text, 'MM'), 'Month') AS month_name,
    ROUND(SUM(revenue) FILTER (WHERE year = 2023), 2) AS revenue_2023,
    ROUND(SUM(revenue) FILTER (WHERE year = 2024), 2) AS revenue_2024,
    ROUND(
        (SUM(revenue) FILTER (WHERE year = 2024) - SUM(revenue) FILTER (WHERE year = 2023))
        / NULLIF(SUM(revenue) FILTER (WHERE year = 2023), 0) * 100
    , 1) AS yoy_growth_pct
FROM monthly_category_revenue
WHERE year IN (2023, 2024)
GROUP BY category, month_num
ORDER BY category, month_num;

-- EXPLANATION:
-- This creates a year-over-year comparison grid by category and month.
-- FILTER (WHERE year = XXXX) pivots years into columns.
-- YoY growth shows which categories are growing or declining.
-- This type of report is standard in finance and business reviews.

