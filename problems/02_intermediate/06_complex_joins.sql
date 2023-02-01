-- ============================================
-- Problem 6: Complex Joins
-- Difficulty: Medium
-- Topics: Self-joins, multiple join conditions, anti-joins, cross joins
-- ============================================

-- PROBLEM 6a:
-- Build an org chart: show each employee with their direct manager's name.
-- Include employees who have no manager (show 'None' for their manager).

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, manager_id, department_id, job_title, salary, ...)

-- HINT:
-- A self-join joins a table to itself. Use LEFT JOIN so employees
-- without managers still appear.

-- SOLUTION:
SELECT
    e.first_name || ' ' || e.last_name AS employee,
    e.job_title,
    COALESCE(m.first_name || ' ' || m.last_name, 'None') AS manager,
    COALESCE(m.job_title, 'N/A') AS manager_title,
    d.name AS department
FROM employees e
LEFT JOIN employees m   ON e.manager_id = m.employee_id
INNER JOIN departments d ON e.department_id = d.department_id
ORDER BY d.name, manager, employee;

-- EXPLANATION:
-- Self-join: we alias the employees table twice (e for employee, m for manager).
-- e.manager_id = m.employee_id links each employee to their manager's record.
-- LEFT JOIN ensures department heads (manager_id IS NULL) are included.


-- ============================================

-- PROBLEM 6b:
-- Find all pairs of employees in the same department who were hired
-- within 30 days of each other. These are potential "onboarding buddies."

-- HINT:
-- Self-join on department_id. Use a condition to avoid pairing an
-- employee with themselves, and avoid duplicate pairs (A,B) and (B,A).

-- SOLUTION:
SELECT
    e1.first_name || ' ' || e1.last_name AS employee_1,
    e2.first_name || ' ' || e2.last_name AS employee_2,
    d.name AS department,
    e1.hire_date AS hire_date_1,
    e2.hire_date AS hire_date_2,
    ABS(e1.hire_date - e2.hire_date) AS days_apart
FROM employees e1
INNER JOIN employees e2 ON e1.department_id = e2.department_id
                       AND e1.employee_id < e2.employee_id  -- avoid duplicates & self-pairs
INNER JOIN departments d ON e1.department_id = d.department_id
WHERE ABS(e1.hire_date - e2.hire_date) <= 30
ORDER BY days_apart, department;

-- EXPLANATION:
-- e1.employee_id < e2.employee_id prevents:
--   1. Self-pairs (where e1 = e2)
--   2. Duplicate pairs (shows (Alice,Bob) but not (Bob,Alice))
-- ABS() handles cases where either employee could have been hired first.
-- PostgreSQL allows date subtraction directly to get days difference.


-- ============================================

-- PROBLEM 6c:
-- Generate a revenue matrix: for each product category, show the total
-- revenue from each sales channel (web, mobile, in_store, phone).
-- Include categories with zero sales in some channels.

-- HINT:
-- CROSS JOIN categories with channels to create all combinations,
-- then LEFT JOIN to actual sales data.

-- SOLUTION:
SELECT
    cat.name AS category,
    ch.channel,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS revenue
FROM categories cat
CROSS JOIN (VALUES ('web'), ('mobile'), ('in_store'), ('phone')) AS ch(channel)
LEFT JOIN products p    ON cat.category_id = p.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o       ON oi.order_id = o.order_id AND o.channel = ch.channel
                         AND o.status = 'delivered'
GROUP BY cat.name, ch.channel
ORDER BY cat.name, ch.channel;

-- EXPLANATION:
-- CROSS JOIN creates every (category, channel) combination.
-- LEFT JOINs ensure categories/channels with no sales show 0 rather than being excluded.
-- The channel filter goes in the JOIN condition (not WHERE) to preserve the LEFT JOIN behavior.
-- Putting it in WHERE would convert the LEFT JOIN into an INNER JOIN effectively.
