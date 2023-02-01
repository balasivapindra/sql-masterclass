-- ============================================
-- Problem 47: Marketplace Matching
-- Difficulty: Hard
-- Topics: Matching algorithms, scoring, ranking candidates
-- ============================================

-- PROBLEM:
-- Build a product recommendation engine that suggests products to
-- customers based on: purchase history, category affinity, price range
-- preferences, and what similar customers bought.

-- SCHEMA REFERENCE:
-- customers, orders, order_items, products, categories

-- HINT:
-- Collaborative filtering: "customers who bought X also bought Y."
-- Content-based: match on category and price range preferences.

-- SOLUTION:

-- Part 1: Find each customer's preferences
WITH customer_preferences AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        -- Category affinity (most-purchased categories)
        MODE() WITHIN GROUP (ORDER BY cat.category_id) AS preferred_category_id,
        -- Price range
        AVG(oi.unit_price) AS avg_price_paid,
        MIN(oi.unit_price) AS min_price_paid,
        MAX(oi.unit_price) AS max_price_paid,
        -- Products already purchased
        array_agg(DISTINCT oi.product_id) AS purchased_product_ids
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    INNER JOIN categories cat ON p.category_id = cat.category_id
    WHERE o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name
),
-- Part 2: Collaborative filtering - find similar customers
customer_similarity AS (
    SELECT
        cp1.customer_id AS target_customer,
        cp2.customer_id AS similar_customer,
        -- Count shared purchases
        (SELECT COUNT(*)
         FROM UNNEST(cp1.purchased_product_ids) a
         INNER JOIN UNNEST(cp2.purchased_product_ids) b ON a = b
        ) AS shared_products
    FROM customer_preferences cp1
    CROSS JOIN customer_preferences cp2
    WHERE cp1.customer_id != cp2.customer_id
      AND cp1.customer_id <= 10  -- limit for demo
),
-- Part 3: Products bought by similar customers but not by target
recommendations AS (
    SELECT
        cs.target_customer,
        oi.product_id,
        p.name AS product_name,
        p.price,
        cat.name AS category,
        COUNT(DISTINCT cs.similar_customer) AS recommended_by_n_similar,
        cs.shared_products AS similarity_score
    FROM customer_similarity cs
    INNER JOIN orders o ON cs.similar_customer = o.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    INNER JOIN categories cat ON p.category_id = cat.category_id
    INNER JOIN customer_preferences cp ON cs.target_customer = cp.customer_id
    WHERE o.status = 'delivered'
      AND oi.product_id != ALL(cp.purchased_product_ids)  -- not already purchased
      AND cs.shared_products >= 2  -- at least 2 products in common
    GROUP BY cs.target_customer, oi.product_id, p.name, p.price, cat.name, cs.shared_products
)
SELECT
    cp.customer,
    r.product_name,
    r.price,
    r.category,
    r.recommended_by_n_similar AS similar_buyers,
    ROW_NUMBER() OVER (PARTITION BY r.target_customer ORDER BY r.recommended_by_n_similar DESC) AS rec_rank
FROM recommendations r
INNER JOIN customer_preferences cp ON r.target_customer = cp.customer_id
WHERE ROW_NUMBER() OVER (PARTITION BY r.target_customer ORDER BY r.recommended_by_n_similar DESC) <= 5
ORDER BY cp.customer, rec_rank;

-- EXPLANATION:
-- This implements basic collaborative filtering in pure SQL:
-- 1. Build customer preference profiles (categories, price ranges, products bought).
-- 2. Find similar customers (those who bought many of the same products).
-- 3. Recommend products that similar customers bought but the target hasn't.
-- MODE() returns the most frequent value (preferred category).
-- != ALL(array) checks that the product is NOT in the already-purchased array.
-- In production, this would use vector similarity or ML models, but the SQL
-- version demonstrates the algorithmic logic clearly.
