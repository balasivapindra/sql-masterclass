-- ============================================
-- Problem 27: JSON Functions
-- Difficulty: Hard
-- Topics: JSONB, json operators, json_agg, jsonb_path_query
-- ============================================

-- PROBLEM 27a:
-- Query the page_events table to extract data from the JSONB event_data
-- column. Find all 'add_to_cart' events and extract the product details.

-- SCHEMA REFERENCE:
-- page_events(event_id, session_id, event_type, page_url, event_timestamp, event_data JSONB)
-- event_data examples:
--   {"product_id": 5, "quantity": 2}          (add_to_cart)
--   {"referrer": "https://google.com", "load_time_ms": 450}  (page_view)
--   {"order_total": 125.50}                   (purchase)

-- HINT:
-- Use -> for JSON object access, ->> for text extraction, ::int for casting.

-- SOLUTION:
SELECT
    pe.event_id,
    pe.session_id,
    pe.event_timestamp,
    pe.event_data,
    -- Extract fields from JSONB
    (pe.event_data ->> 'product_id')::int AS product_id,
    (pe.event_data ->> 'quantity')::int AS quantity,
    p.name AS product_name,
    p.price,
    (pe.event_data ->> 'quantity')::int * p.price AS potential_revenue
FROM page_events pe
LEFT JOIN products p ON (pe.event_data ->> 'product_id')::int = p.product_id
WHERE pe.event_type = 'add_to_cart'
  AND pe.event_data ? 'product_id'  -- has the key 'product_id'
ORDER BY pe.event_timestamp DESC
LIMIT 20;

-- EXPLANATION:
-- -> returns a JSON object (keeps the JSON type).
-- ->> returns text (extracts as string, then cast as needed).
-- ? checks if a key exists in the JSONB object.
-- @> checks if the JSONB contains another JSONB: event_data @> '{"quantity": 1}'
-- We JOIN on extracted values to enrich the event data with product details.
-- JSONB is indexed and supports GIN indexes for fast key lookups.


-- ============================================

-- PROBLEM 27b:
-- Aggregate order data into JSON format: for each customer, create
-- a JSON array of their orders and a summary JSON object.

-- HINT:
-- json_agg() aggregates rows into a JSON array.
-- json_build_object() creates JSON objects from key-value pairs.

-- SOLUTION:
WITH customer_orders AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.email,
        o.order_id,
        o.order_date,
        o.total_amount,
        o.status
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.status = 'delivered'
)
SELECT
    customer_id,
    customer_name,
    email,
    -- JSON summary object
    jsonb_build_object(
        'total_orders', COUNT(*),
        'total_spent', ROUND(SUM(total_amount), 2),
        'avg_order_value', ROUND(AVG(total_amount), 2),
        'first_order', MIN(order_date)::date,
        'last_order', MAX(order_date)::date
    ) AS summary,
    -- JSON array of order details
    jsonb_agg(
        jsonb_build_object(
            'order_id', order_id,
            'date', order_date::date,
            'amount', total_amount
        ) ORDER BY order_date DESC
    ) AS order_history
FROM customer_orders
GROUP BY customer_id, customer_name, email
HAVING COUNT(*) >= 3
ORDER BY SUM(total_amount) DESC
LIMIT 10;

-- EXPLANATION:
-- jsonb_build_object('key', value, ...): creates a JSONB object.
-- jsonb_agg(): aggregates rows into a JSONB array (like STRING_AGG but for JSON).
-- ORDER BY inside jsonb_agg controls the array element ordering.
-- This pattern is useful for:
--   1. Building API responses directly in SQL
--   2. Creating denormalized JSON documents for NoSQL-style access
--   3. Data export in structured format


-- ============================================

-- PROBLEM 27c:
-- Analyze page_view events to compute average load times from the
-- JSONB data. Find the slowest pages and sessions.

-- HINT:
-- Extract 'load_time_ms' from event_data, aggregate by page.

-- SOLUTION:
WITH page_load_times AS (
    SELECT
        pe.page_url,
        pe.session_id,
        pe.event_timestamp,
        (pe.event_data ->> 'load_time_ms')::int AS load_time_ms,
        s.device_type,
        s.browser
    FROM page_events pe
    INNER JOIN sessions s ON pe.session_id = s.session_id
    WHERE pe.event_type = 'page_view'
      AND pe.event_data ? 'load_time_ms'
      AND (pe.event_data ->> 'load_time_ms')::int > 0
)
SELECT
    page_url,
    COUNT(*) AS page_views,
    ROUND(AVG(load_time_ms), 0) AS avg_load_ms,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY load_time_ms) AS median_load_ms,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY load_time_ms) AS p95_load_ms,
    MAX(load_time_ms) AS max_load_ms,
    -- Breakdown by device
    ROUND(AVG(load_time_ms) FILTER (WHERE device_type = 'mobile'), 0) AS mobile_avg_ms,
    ROUND(AVG(load_time_ms) FILTER (WHERE device_type = 'desktop'), 0) AS desktop_avg_ms,
    -- Performance SLA check
    ROUND(
        COUNT(*) FILTER (WHERE load_time_ms > 500) * 100.0 / COUNT(*), 1
    ) AS pct_over_500ms
FROM page_load_times
GROUP BY page_url
ORDER BY avg_load_ms DESC;

-- EXPLANATION:
-- We extract numeric data from JSONB and aggregate it like any other column.
-- P95 (95th percentile) is the standard performance metric: 95% of loads are faster.
-- The mobile vs desktop breakdown reveals if performance issues are device-specific.
-- pct_over_500ms shows what percentage of page loads exceed the SLA threshold.
-- This combines JSONB extraction with traditional analytics in a single query.
