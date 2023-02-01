-- ============================================
-- Problem 48: Event Sequence Analysis
-- Difficulty: Hard
-- Topics: Event ordering, path analysis, sequence detection
-- ============================================

-- PROBLEM:
-- Analyze the sequence of page events to find:
-- 1. Most common navigation paths (page A -> page B -> page C)
-- 2. Pages that lead to conversions vs bounce
-- 3. Average steps to conversion

-- SCHEMA REFERENCE:
-- sessions(session_id, customer_id, ...)
-- page_events(event_id, session_id, event_type, page_url, event_timestamp, ...)

-- HINT:
-- Use LEAD to get the next event in sequence.
-- STRING_AGG to build navigation paths.

-- SOLUTION:

-- Part 1: Build navigation paths
WITH ordered_events AS (
    SELECT
        pe.session_id,
        pe.event_type,
        pe.page_url,
        pe.event_timestamp,
        ROW_NUMBER() OVER (PARTITION BY pe.session_id ORDER BY pe.event_timestamp) AS step,
        LEAD(pe.page_url) OVER (PARTITION BY pe.session_id ORDER BY pe.event_timestamp) AS next_page,
        LEAD(pe.event_type) OVER (PARTITION BY pe.session_id ORDER BY pe.event_timestamp) AS next_event
    FROM page_events pe
),
session_paths AS (
    SELECT
        session_id,
        STRING_AGG(page_url, ' -> ' ORDER BY step) AS full_path,
        COUNT(*) AS path_length,
        BOOL_OR(event_type = 'purchase') AS converted
    FROM ordered_events
    GROUP BY session_id
)
-- Most common paths for converting sessions
SELECT
    full_path,
    path_length,
    COUNT(*) AS occurrences,
    SUM(CASE WHEN converted THEN 1 ELSE 0 END) AS conversions,
    ROUND(AVG(CASE WHEN converted THEN 1.0 ELSE 0.0 END) * 100, 1) AS conversion_rate
FROM session_paths
GROUP BY full_path, path_length
HAVING COUNT(*) >= 3
ORDER BY conversion_rate DESC, occurrences DESC
LIMIT 20;

-- Part 2: Page transition matrix
SELECT
    page_url AS from_page,
    next_page AS to_page,
    COUNT(*) AS transitions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY page_url), 1) AS pct_of_exits
FROM ordered_events
WHERE next_page IS NOT NULL
GROUP BY page_url, next_page
ORDER BY page_url, transitions DESC;

-- Part 3: Steps to conversion
WITH conversion_steps AS (
    SELECT
        session_id,
        MIN(step) FILTER (WHERE event_type = 'purchase') AS conversion_step,
        COUNT(*) AS total_steps
    FROM ordered_events
    GROUP BY session_id
)
SELECT
    conversion_step AS steps_to_convert,
    COUNT(*) AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM conversion_steps
WHERE conversion_step IS NOT NULL
GROUP BY conversion_step
ORDER BY conversion_step;

-- EXPLANATION:
-- Navigation paths show the exact user journey through the site.
-- STRING_AGG with ORDER BY builds the path in chronological order.
-- The transition matrix shows: "from page X, what % go to page Y?"
-- This identifies optimal paths (lead to conversion) and dead ends (bounce).
-- Steps to conversion tells us how many interactions are needed before purchase.
-- In production, this feeds into UX optimization and funnel redesign.
