-- ============================================
-- Problem 20: Recursive CTEs - Hierarchy
-- Difficulty: Hard
-- Topics: Recursive CTE, tree traversal, org charts, category trees
-- ============================================

-- PROBLEM 20a:
-- Build a complete org chart showing the management chain from each
-- employee up to the CEO. Include the depth level and full path.

-- SCHEMA REFERENCE:
-- employees(employee_id, first_name, last_name, manager_id, department_id, ...)

-- HINT:
-- Recursive CTE has two parts: anchor (base case) and recursive (step).
-- The anchor selects root nodes (no manager); recursion joins children.

-- SOLUTION:
WITH RECURSIVE org_chart AS (
    -- Anchor: start with employees who have no manager (top of org)
    SELECT
        employee_id,
        first_name || ' ' || last_name AS employee_name,
        job_title,
        manager_id,
        department_id,
        salary,
        1 AS depth,
        ARRAY[first_name || ' ' || last_name] AS management_chain,
        (first_name || ' ' || last_name)::text AS path
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    -- Recursive: find employees whose manager is in the current result set
    SELECT
        e.employee_id,
        e.first_name || ' ' || e.last_name,
        e.job_title,
        e.manager_id,
        e.department_id,
        e.salary,
        oc.depth + 1,
        oc.management_chain || (e.first_name || ' ' || e.last_name),
        oc.path || ' > ' || e.first_name || ' ' || e.last_name
    FROM employees e
    INNER JOIN org_chart oc ON e.manager_id = oc.employee_id
)
SELECT
    REPEAT('  ', depth - 1) || employee_name AS org_tree,
    job_title,
    depth,
    path AS reporting_chain,
    salary,
    d.name AS department
FROM org_chart
INNER JOIN departments d ON department_id = d.department_id
ORDER BY path;

-- EXPLANATION:
-- WITH RECURSIVE works in iterations:
--   Iteration 0: Anchor query runs, producing root nodes (VPs/C-level).
--   Iteration 1: Recursive query joins employees to iteration 0 results.
--   Iteration 2: Recursive query joins employees to iteration 1 results.
--   ... continues until no new rows are produced.
-- ARRAY accumulates the management chain as an array.
-- REPEAT('  ', depth-1) creates indentation for visual tree display.
-- The path column creates a sortable string for correct tree ordering.


-- ============================================

-- PROBLEM 20b:
-- Navigate the category hierarchy. For each leaf category (no children),
-- show the full category path from root to leaf.

-- HINT:
-- Anchor on root categories (parent_id IS NULL), recurse to children.

-- SOLUTION:
WITH RECURSIVE category_tree AS (
    -- Anchor: root categories
    SELECT
        category_id,
        name,
        parent_id,
        1 AS depth,
        name::text AS full_path,
        ARRAY[category_id] AS id_path
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    -- Recursive: child categories
    SELECT
        c.category_id,
        c.name,
        c.parent_id,
        ct.depth + 1,
        ct.full_path || ' > ' || c.name,
        ct.id_path || c.category_id
    FROM categories c
    INNER JOIN category_tree ct ON c.parent_id = ct.category_id
)
SELECT
    ct.full_path,
    ct.depth,
    ct.name AS category_name,
    COUNT(p.product_id) AS product_count,
    COALESCE(SUM(p.stock_quantity), 0) AS total_stock,
    -- Is this a leaf category? (no children)
    CASE
        WHEN NOT EXISTS (
            SELECT 1 FROM categories c2 WHERE c2.parent_id = ct.category_id
        ) THEN 'Leaf'
        ELSE 'Branch'
    END AS node_type
FROM category_tree ct
LEFT JOIN products p ON ct.category_id = p.category_id
GROUP BY ct.category_id, ct.full_path, ct.depth, ct.name
ORDER BY ct.full_path;

-- EXPLANATION:
-- This traverses the category tree top-down (root to leaves).
-- The id_path array stores the path as category IDs (useful for filtering subtrees).
-- Leaf nodes have no children (no other category has this as parent_id).
-- Product counts tell us which categories are actively used vs organizational.


-- ============================================

-- PROBLEM 20c:
-- Calculate the total salary cost under each manager, including
-- all reports at every level (direct + indirect).

-- HINT:
-- Recursive CTE to find all reports, then aggregate by manager.

-- SOLUTION:
WITH RECURSIVE all_reports AS (
    -- Anchor: each manager's direct reports
    SELECT
        e.manager_id AS manager_id,
        e.employee_id AS report_id,
        e.salary AS report_salary,
        1 AS levels_down
    FROM employees e
    WHERE e.manager_id IS NOT NULL

    UNION ALL

    -- Recursive: the reports' reports (indirect)
    SELECT
        ar.manager_id,         -- keep the original top manager
        e.employee_id,
        e.salary,
        ar.levels_down + 1
    FROM employees e
    INNER JOIN all_reports ar ON e.manager_id = ar.report_id
)
SELECT
    m.first_name || ' ' || m.last_name AS manager,
    m.job_title,
    m.salary AS own_salary,
    COUNT(ar.report_id) AS total_reports,
    COUNT(ar.report_id) FILTER (WHERE ar.levels_down = 1) AS direct_reports,
    COUNT(ar.report_id) FILTER (WHERE ar.levels_down > 1) AS indirect_reports,
    SUM(ar.report_salary) AS total_team_salary,
    SUM(ar.report_salary) + m.salary AS total_cost_under_manager,
    MAX(ar.levels_down) AS deepest_level
FROM all_reports ar
INNER JOIN employees m ON ar.manager_id = m.employee_id
GROUP BY m.employee_id, m.first_name, m.last_name, m.job_title, m.salary
ORDER BY total_cost_under_manager DESC;

-- EXPLANATION:
-- The key insight: we keep the ORIGINAL manager_id through all recursion levels.
-- This means when we aggregate, we get ALL reports (direct + indirect) per manager.
-- FILTER (WHERE levels_down = 1) counts only direct reports.
-- total_cost_under_manager = manager's salary + all reports' salaries.
-- This is exactly the query HR/Finance uses for headcount and budget planning.
