-- ============================================
-- Problem 50: Classic SQL Interview Questions
-- Difficulty: Mixed (Easy to Hard)
-- Topics: The 10 most-asked SQL interview questions
-- ============================================

-- This file contains 10 classic SQL interview problems.
-- For each one: read the problem, try to solve it, then check the solution.


-- ============================================
-- Q1: Second Highest Salary (Easy)
-- ============================================

-- PROBLEM:
-- Find the second highest salary from the employees table.
-- If there's no second highest (e.g., all same salary), return NULL.

-- SOLUTION:
SELECT MAX(salary) AS second_highest_salary
FROM employees
WHERE salary < (SELECT MAX(salary) FROM employees);

-- Alternative using DENSE_RANK:
SELECT salary AS second_highest_salary
FROM (
    SELECT salary, DENSE_RANK() OVER (ORDER BY salary DESC) AS rnk
    FROM employees
) ranked
WHERE rnk = 2
LIMIT 1;


-- ============================================
-- Q2: Nth Highest Salary (Medium)
-- ============================================

-- PROBLEM:
-- Write a query that returns the Nth highest DISTINCT salary.
-- Make it work for any N (parameterizable).

-- SOLUTION:
-- For N = 3:
SELECT DISTINCT salary
FROM employees
ORDER BY salary DESC
OFFSET 2  -- N-1
LIMIT 1;

-- Using window function:
WITH ranked_salaries AS (
    SELECT DISTINCT salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS rank
    FROM employees
)
SELECT salary FROM ranked_salaries WHERE rank = 3;  -- N = 3


-- ============================================
-- Q3: Consecutive Days (Hard)
-- ============================================

-- PROBLEM:
-- Find customers who placed orders on 3 or more consecutive days.

-- SOLUTION:
WITH daily_orders AS (
    SELECT DISTINCT
        customer_id,
        order_date::date AS order_day
    FROM orders
    WHERE status NOT IN ('cancelled')
),
with_groups AS (
    SELECT
        customer_id,
        order_day,
        order_day - (ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_day))::int AS grp
    FROM daily_orders
)
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    MIN(wg.order_day) AS streak_start,
    MAX(wg.order_day) AS streak_end,
    COUNT(*) AS consecutive_days
FROM with_groups wg
INNER JOIN customers c ON wg.customer_id = c.customer_id
GROUP BY wg.customer_id, c.first_name, c.last_name, wg.grp
HAVING COUNT(*) >= 3
ORDER BY consecutive_days DESC;

-- KEY INSIGHT: date - row_number creates a constant for consecutive dates.
-- Dates: Jan 1, Jan 2, Jan 3 -> row_nums: 1, 2, 3 -> grp: Dec 31, Dec 31, Dec 31


-- ============================================
-- Q4: Duplicate Emails (Easy)
-- ============================================

-- PROBLEM:
-- Find all duplicate email addresses and how many times they appear.

-- SOLUTION:
SELECT email, COUNT(*) AS occurrences
FROM customers
GROUP BY email
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- ============================================
-- Q5: Department Top Salary (Medium)
-- ============================================

-- PROBLEM:
-- Find employees who earn the highest salary in their department.

-- SOLUTION:
SELECT d.name AS department, e.first_name || ' ' || e.last_name AS employee, e.salary
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
WHERE (e.department_id, e.salary) IN (
    SELECT department_id, MAX(salary)
    FROM employees
    GROUP BY department_id
)
ORDER BY e.salary DESC;


-- ============================================
-- Q6: Year-over-Year Growth (Medium)
-- ============================================

-- PROBLEM:
-- Calculate the year-over-year revenue growth percentage.

-- SOLUTION:
WITH yearly AS (
    SELECT
        EXTRACT(YEAR FROM order_date) AS year,
        SUM(total_amount) AS revenue
    FROM orders
    WHERE status NOT IN ('cancelled', 'returned')
    GROUP BY EXTRACT(YEAR FROM order_date)
)
SELECT
    year,
    ROUND(revenue, 2) AS revenue,
    LAG(ROUND(revenue, 2)) OVER (ORDER BY year) AS prev_year_revenue,
    ROUND((revenue - LAG(revenue) OVER (ORDER BY year)) /
          NULLIF(LAG(revenue) OVER (ORDER BY year), 0) * 100, 1) AS yoy_growth_pct
FROM yearly
ORDER BY year;


-- ============================================
-- Q7: Running Total (Medium)
-- ============================================

-- PROBLEM:
-- Show each order with a running total of the customer's spending.

-- SOLUTION:
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    o.order_date::date,
    o.total_amount,
    SUM(o.total_amount) OVER (
        PARTITION BY o.customer_id
        ORDER BY o.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_total
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
WHERE o.status = 'delivered'
ORDER BY customer, o.order_date;


-- ============================================
-- Q8: Median Salary by Department (Hard)
-- ============================================

-- PROBLEM:
-- Calculate the median salary for each department.

-- SOLUTION:
SELECT
    d.name AS department,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY e.salary) AS median_salary,
    AVG(e.salary) AS mean_salary,
    ROUND(AVG(e.salary) - PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY e.salary), 2)
        AS mean_median_diff
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id
GROUP BY d.department_id, d.name
ORDER BY median_salary DESC;


-- ============================================
-- Q9: Customers Who Bought All Products in a Category (Hard)
-- ============================================

-- PROBLEM:
-- Find customers who have purchased EVERY product in the 'Technical' category.
-- This is the relational division problem.

-- SOLUTION:
WITH tech_products AS (
    SELECT product_id
    FROM products p
    INNER JOIN categories c ON p.category_id = c.category_id
    WHERE c.name = 'Technical'
),
customer_tech_purchases AS (
    SELECT DISTINCT
        o.customer_id,
        oi.product_id
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE oi.product_id IN (SELECT product_id FROM tech_products)
      AND o.status = 'delivered'
)
SELECT
    c.first_name || ' ' || c.last_name AS customer,
    COUNT(DISTINCT ctp.product_id) AS tech_products_bought,
    (SELECT COUNT(*) FROM tech_products) AS total_tech_products
FROM customer_tech_purchases ctp
INNER JOIN customers c ON ctp.customer_id = c.customer_id
GROUP BY ctp.customer_id, c.first_name, c.last_name
HAVING COUNT(DISTINCT ctp.product_id) = (SELECT COUNT(*) FROM tech_products);

-- KEY INSIGHT: Relational division = "find entities related to ALL items in a set."
-- COUNT(DISTINCT purchased) = COUNT(all items) means they bought everything.


-- ============================================
-- Q10: Moving Average with Gap Handling (Hard)
-- ============================================

-- PROBLEM:
-- Calculate a 7-day moving average of daily revenue,
-- correctly handling days with no orders (count them as $0).

-- SOLUTION:
WITH all_days AS (
    SELECT generate_series(
        (SELECT MIN(order_date)::date FROM orders),
        (SELECT MAX(order_date)::date FROM orders),
        '1 day'::interval
    )::date AS day
),
daily_rev AS (
    SELECT
        ad.day,
        COALESCE(SUM(o.total_amount), 0) AS revenue
    FROM all_days ad
    LEFT JOIN orders o ON ad.day = o.order_date::date
                      AND o.status NOT IN ('cancelled', 'returned')
    GROUP BY ad.day
)
SELECT
    day,
    revenue,
    ROUND(AVG(revenue) OVER (
        ORDER BY day
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_7d
FROM daily_rev
ORDER BY day;

-- KEY INSIGHT: Without gap-filling, the "7-day" average might actually span weeks.
-- Always generate the full date range first, then LEFT JOIN actual data.


-- ============================================
-- INTERVIEW TIPS:
-- ============================================
-- 1. Always clarify: "Should the result include ties?" (ROW_NUMBER vs RANK)
-- 2. Ask about NULL handling: "What if there are NULLs in the data?"
-- 3. Think about edge cases: empty tables, single row, all same values
-- 4. Start with brute force, then optimize (interviewers want to see your thinking)
-- 5. Mention trade-offs: "This uses a window function which requires O(n log n) sort"
-- 6. For consecutive problems, always think "gaps and islands"
-- 7. For "find all" problems, always think "relational division"
-- 8. Practice explaining your query step by step as you write it

