-- ============================================
-- Problem 37: Funnel Analysis
-- Difficulty: Hard
-- Topics: Conversion funnels, drop-off rates, funnel by segment
-- ============================================

-- PROBLEM:
-- Build a conversion funnel from page_view -> add_to_cart -> purchase.
-- Calculate conversion rates between each step and identify where
-- users drop off, segmented by device type.

-- SCHEMA REFERENCE:
-- sessions(session_id, customer_id, device_type, browser, ...)
-- page_events(event_id, session_id, event_type, event_timestamp, event_data, ...)

-- HINT:
-- Count distinct sessions at each funnel step.
-- Use conditional aggregation to compute all steps in one query.

-- SOLUTION:
WITH session_events AS (
    SELECT
        s.session_id,
        s.customer_id,
        s.device_type,
        s.utm_source,
        BOOL_OR(pe.event_type = 'page_view')    AS had_page_view,
        BOOL_OR(pe.event_type = 'search')        AS had_search,
        BOOL_OR(pe.event_type = 'click')          AS had_click,
        BOOL_OR(pe.event_type = 'add_to_cart')   AS had_add_to_cart,
        BOOL_OR(pe.event_type = 'purchase')      AS had_purchase,
        MIN(pe.event_timestamp) FILTER (WHERE pe.event_type = 'page_view') AS first_page_view,
        MIN(pe.event_timestamp) FILTER (WHERE pe.event_type = 'add_to_cart') AS first_add_to_cart,
        MIN(pe.event_timestamp) FILTER (WHERE pe.event_type = 'purchase') AS first_purchase
    FROM sessions s
    INNER JOIN page_events pe ON s.session_id = pe.session_id
    GROUP BY s.session_id, s.customer_id, s.device_type, s.utm_source
)
SELECT
    device_type,
    COUNT(*) AS total_sessions,
    -- Funnel counts
    COUNT(*) FILTER (WHERE had_page_view)    AS step1_page_view,
    COUNT(*) FILTER (WHERE had_add_to_cart)  AS step2_add_to_cart,
    COUNT(*) FILTER (WHERE had_purchase)     AS step3_purchase,
    -- Step-to-step conversion rates
    ROUND(COUNT(*) FILTER (WHERE had_add_to_cart) * 100.0 /
          NULLIF(COUNT(*) FILTER (WHERE had_page_view), 0), 1)
        AS view_to_cart_pct,
    ROUND(COUNT(*) FILTER (WHERE had_purchase) * 100.0 /
          NULLIF(COUNT(*) FILTER (WHERE had_add_to_cart), 0), 1)
        AS cart_to_purchase_pct,
    -- Overall conversion
    ROUND(COUNT(*) FILTER (WHERE had_purchase) * 100.0 /
          NULLIF(COUNT(*) FILTER (WHERE had_page_view), 0), 1)
        AS overall_conversion_pct,
    -- Average time between steps
    ROUND(AVG(EXTRACT(EPOCH FROM (first_add_to_cart - first_page_view)) / 60)
          FILTER (WHERE had_add_to_cart), 1) AS avg_min_to_cart,
    ROUND(AVG(EXTRACT(EPOCH FROM (first_purchase - first_add_to_cart)) / 60)
          FILTER (WHERE had_purchase), 1) AS avg_min_cart_to_buy
FROM session_events
GROUP BY device_type
ORDER BY total_sessions DESC;

-- EXPLANATION:
-- BOOL_OR aggregates boolean values: TRUE if ANY row in the group is TRUE.
-- FILTER (WHERE ...) counts only sessions that reached each step.
-- Step-to-step rates show WHERE users drop off:
--   Low view-to-cart: product page issues (pricing, descriptions, images)
--   Low cart-to-purchase: checkout friction (payment, shipping, trust)
-- Time between steps helps identify user hesitation points.
-- Segmenting by device reveals if mobile checkout is underperforming.
-- This is the core query behind any product analytics dashboard.
