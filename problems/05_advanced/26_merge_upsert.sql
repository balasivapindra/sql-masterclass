-- ============================================
-- Problem 26: MERGE and UPSERT
-- Difficulty: Hard
-- Topics: INSERT ON CONFLICT, MERGE (SQL:2003), upsert patterns
-- ============================================

-- PROBLEM 26a:
-- Implement an upsert: insert new customers or update existing ones
-- based on email. If the email exists, update the name and tier.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, email, tier, ...)

-- HINT:
-- PostgreSQL uses INSERT ... ON CONFLICT ... DO UPDATE.
-- The EXCLUDED pseudo-table contains the values that were attempted to be inserted.

-- SOLUTION:

-- Create a staging table with incoming data
CREATE TEMP TABLE customer_updates (
    first_name VARCHAR(50),
    last_name  VARCHAR(50),
    email      VARCHAR(150),
    tier       VARCHAR(20)
);

INSERT INTO customer_updates VALUES
    ('Emma',  'Smith-Johnson', 'emma.smith1@email.com', 'gold'),     -- existing customer, update name
    ('Brand', 'New',           'brand.new@email.com',   'standard'), -- new customer
    ('Test',  'User',          'test.user@email.com',   'silver');   -- new customer

-- Upsert: insert or update on email conflict
INSERT INTO customers (first_name, last_name, email, signup_date, tier)
SELECT first_name, last_name, email, CURRENT_DATE, tier
FROM customer_updates
ON CONFLICT (email) DO UPDATE SET
    first_name = EXCLUDED.first_name,
    last_name  = EXCLUDED.last_name,
    tier       = EXCLUDED.tier
RETURNING customer_id, first_name, last_name, email, tier,
          CASE xmax WHEN 0 THEN 'INSERTED' ELSE 'UPDATED' END AS action;

-- Cleanup
DROP TABLE IF EXISTS customer_updates;

-- EXPLANATION:
-- ON CONFLICT (email): when a row with the same email already exists...
-- DO UPDATE SET: ...update these columns instead of failing.
-- EXCLUDED: a virtual table containing the row that would have been inserted.
-- RETURNING: shows what happened (useful for logging/auditing).
-- The xmax trick: xmax = 0 means the row was just inserted (no prior version).
-- This is the PostgreSQL equivalent of MySQL's INSERT ... ON DUPLICATE KEY UPDATE.


-- ============================================

-- PROBLEM 26b:
-- Implement a conditional upsert: only update if the new data is
-- "better" (e.g., higher tier, more recent information).

-- HINT:
-- Add a WHERE clause to the DO UPDATE to make it conditional.

-- SOLUTION:
-- Only upgrade tier, never downgrade
INSERT INTO customers (first_name, last_name, email, signup_date, tier)
VALUES ('Test', 'Upgrade', 'test.upgrade@email.com', CURRENT_DATE, 'gold')
ON CONFLICT (email) DO UPDATE SET
    tier = EXCLUDED.tier,
    first_name = EXCLUDED.first_name,
    last_name = EXCLUDED.last_name
WHERE
    -- Only update if new tier is higher than current tier
    ARRAY_POSITION(ARRAY['standard','silver','gold','platinum'], EXCLUDED.tier)
    > ARRAY_POSITION(ARRAY['standard','silver','gold','platinum'], customers.tier)
    -- Or if current tier is NULL
    OR customers.tier IS NULL;

-- EXPLANATION:
-- The WHERE clause in DO UPDATE makes the update conditional.
-- ARRAY_POSITION converts tier names to numeric order for comparison.
-- 'platinum' (position 4) > 'gold' (position 3) > 'silver' (2) > 'standard' (1).
-- If the condition is false, the row is neither inserted nor updated (no-op).
-- This prevents data quality regressions when merging from multiple sources.


-- ============================================

-- PROBLEM 26c:
-- Bulk update product prices from a staging table, tracking what changed.

-- HINT:
-- Use a CTE with UPDATE ... RETURNING to capture changes.

-- SOLUTION:
-- Simulate a price update batch
CREATE TEMP TABLE price_updates (
    product_id INT,
    new_price  NUMERIC(10,2),
    reason     TEXT
);

INSERT INTO price_updates VALUES
    (1,  1349.99, 'Annual price increase'),
    (6,   849.99, 'Competitive adjustment'),
    (11,  159.99, 'Cost increase pass-through'),
    (999, 9.99,   'Non-existent product');

-- Update with change tracking
WITH applied_updates AS (
    UPDATE products p
    SET
        price = pu.new_price,
        updated_at = NOW()
    FROM price_updates pu
    WHERE p.product_id = pu.product_id
      AND p.price != pu.new_price  -- only update if price actually changes
    RETURNING p.product_id, p.name,
              p.price AS old_price,   -- note: this is the NEW price after update
              pu.new_price,
              pu.reason
)
SELECT
    au.product_id,
    au.name,
    au.new_price,
    au.reason,
    'UPDATED' AS action
FROM applied_updates au
UNION ALL
SELECT
    pu.product_id,
    COALESCE(p.name, 'NOT FOUND'),
    pu.new_price,
    pu.reason,
    CASE WHEN p.product_id IS NULL THEN 'NOT FOUND' ELSE 'NO CHANGE' END AS action
FROM price_updates pu
LEFT JOIN products p ON pu.product_id = p.product_id
WHERE pu.product_id NOT IN (SELECT product_id FROM applied_updates);

DROP TABLE IF EXISTS price_updates;

-- EXPLANATION:
-- CTE with UPDATE ... RETURNING captures which rows were actually updated.
-- The UNION ALL adds rows for products that weren't updated (not found or no change).
-- This audit trail pattern is essential for data pipeline operations.
-- In production, you'd INSERT these results into an audit log table.
