-- ============================================
-- Problem 28: Array Operations
-- Difficulty: Hard
-- Topics: ARRAY, UNNEST, array_agg, ANY, ALL, array operators
-- ============================================

-- PROBLEM 28a:
-- Find customers who have purchased products from at least 3 different
-- categories. List the categories they've bought from as an array.

-- SCHEMA REFERENCE:
-- customers, orders, order_items, products, categories

-- HINT:
-- Use array_agg(DISTINCT ...) to collect unique categories per customer.
-- Use array_length() or cardinality() to filter.

-- SOLUTION:
WITH customer_categories AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        array_agg(DISTINCT cat.name ORDER BY cat.name) AS categories_purchased,
        COUNT(DISTINCT cat.category_id) AS category_count,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(oi.quantity * oi.unit_price) AS total_spent
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    INNER JOIN categories cat ON p.category_id = cat.category_id
    WHERE o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name
)
SELECT
    customer,
    category_count,
    categories_purchased,
    order_count,
    ROUND(total_spent, 2) AS total_spent
FROM customer_categories
WHERE category_count >= 3
ORDER BY category_count DESC, total_spent DESC;

-- EXPLANATION:
-- array_agg(DISTINCT cat.name ORDER BY cat.name) creates a sorted, unique array.
-- PostgreSQL arrays are powerful: they can store multiple values in a single column.
-- cardinality(array) = array_length(array, 1) = number of elements.
-- Arrays are useful for denormalization and avoiding many-to-many join tables.


-- ============================================

-- PROBLEM 28b:
-- Use UNNEST to expand arrays and find product "baskets" --
-- sets of products commonly purchased together.

-- HINT:
-- UNNEST expands an array into rows. Self-join to find co-purchases.

-- SOLUTION:
WITH order_products AS (
    -- For each order, create an array of product IDs
    SELECT
        o.order_id,
        array_agg(DISTINCT oi.product_id ORDER BY oi.product_id) AS product_ids,
        array_agg(DISTINCT p.name ORDER BY p.name) AS product_names
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    WHERE o.status = 'delivered'
    GROUP BY o.order_id
    HAVING COUNT(DISTINCT oi.product_id) >= 2  -- orders with 2+ unique products
),
product_pairs AS (
    -- Expand each order into all unique product pairs
    SELECT
        p1.product_id AS product_a,
        p1_name.name AS product_a_name,
        p2.product_id AS product_b,
        p2_name.name AS product_b_name
    FROM order_products op,
         UNNEST(op.product_ids) AS p1(product_id),
         UNNEST(op.product_ids) AS p2(product_id)
    INNER JOIN products p1_name ON p1.product_id = p1_name.product_id
    INNER JOIN products p2_name ON p2.product_id = p2_name.product_id
    WHERE p1.product_id < p2.product_id  -- avoid duplicates and self-pairs
)
SELECT
    product_a_name,
    product_b_name,
    COUNT(*) AS times_bought_together,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(DISTINCT order_id) FROM order_products), 1)
        AS pct_of_multi_item_orders
FROM product_pairs
GROUP BY product_a_name, product_b_name
HAVING COUNT(*) >= 3
ORDER BY times_bought_together DESC
LIMIT 20;

-- EXPLANATION:
-- UNNEST(array) expands each element into its own row.
-- Double UNNEST creates a cross product of products within each order.
-- p1 < p2 avoids counting (A,B) and (B,A) as different pairs.
-- This is the SQL version of "market basket analysis" / association rules.
-- The results show which products are frequently purchased together.


-- ============================================

-- PROBLEM 28c:
-- Use array operators to find customers whose purchase history
-- includes ALL products from a specific "must-have" set.

-- HINT:
-- The @> operator checks if one array contains all elements of another.

-- SOLUTION:
-- Find customers who have bought ALL of these product IDs: {1, 6, 11}
WITH customer_product_arrays AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        array_agg(DISTINCT oi.product_id) AS products_purchased
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name
)
SELECT
    customer,
    cardinality(products_purchased) AS unique_products_bought,
    products_purchased,
    -- Check various array conditions
    products_purchased @> ARRAY[1, 6]     AS bought_products_1_and_6,
    products_purchased && ARRAY[1, 6, 11] AS bought_any_of_1_6_11,
    1 = ANY(products_purchased)           AS bought_product_1,
    NOT (99 = ANY(products_purchased))    AS did_not_buy_product_99
FROM customer_product_arrays
WHERE products_purchased @> ARRAY[1, 6]  -- contains BOTH product 1 AND 6
ORDER BY cardinality(products_purchased) DESC
LIMIT 15;

-- EXPLANATION:
-- Array operators:
--   @>  "contains": ARRAY[1,2,3] @> ARRAY[1,2] = TRUE
--   <@  "is contained by": ARRAY[1,2] <@ ARRAY[1,2,3] = TRUE
--   &&  "overlaps" (any element in common): ARRAY[1,2] && ARRAY[2,3] = TRUE
--   =   "equals": same elements in same order
-- ANY/ALL work with arrays:
--   value = ANY(array): true if value is in the array
--   value = ALL(array): true if value equals every element
-- These are powerful for set membership queries without joins.
