-- ============================================
-- Problem 38: Session Analysis
-- Difficulty: Hard
-- Topics: Session metrics, engagement scoring, sessionization
-- ============================================

-- PROBLEM:
-- Analyze user sessions to calculate engagement metrics: session duration,
-- pages per session, bounce rate, and engagement score.
-- Also implement sessionization: grouping events into sessions based
-- on a 30-minute inactivity threshold.

-- SCHEMA REFERENCE:
-- sessions(session_id, customer_id, session_start, session_end, device_type, ...)
-- page_events(event_id, session_id, event_type, page_url, event_timestamp, ...)

-- HINT:
-- Session duration = session_end - session_start.
-- Bounce = session with only 1 page view.
-- Sessionization uses LAG to detect gaps > 30 minutes.

-- SOLUTION:

-- Part 1: Session-level metrics
WITH session_metrics AS (
    SELECT
        s.session_id,
        s.customer_id,
        s.device_type,
        s.session_start,
        s.session_end,
        EXTRACT(EPOCH FROM (s.session_end - s.session_start)) / 60 AS duration_min,
        COUNT(pe.event_id) AS total_events,
        COUNT(pe.event_id) FILTER (WHERE pe.event_type = 'page_view') AS page_views,
        COUNT(pe.event_id) FILTER (WHERE pe.event_type = 'add_to_cart') AS cart_adds,
        COUNT(pe.event_id) FILTER (WHERE pe.event_type = 'purchase') AS purchases,
        COUNT(DISTINCT pe.page_url) AS unique_pages
    FROM sessions s
    LEFT JOIN page_events pe ON s.session_id = pe.session_id
    GROUP BY s.session_id, s.customer_id, s.device_type, s.session_start, s.session_end
)
SELECT
    device_type,
    COUNT(*) AS total_sessions,
    ROUND(AVG(duration_min), 1) AS avg_duration_min,
    ROUND(AVG(page_views), 1) AS avg_page_views,
    ROUND(AVG(unique_pages), 1) AS avg_unique_pages,
    -- Bounce rate: sessions with only 1 page view
    ROUND(COUNT(*) FILTER (WHERE page_views <= 1) * 100.0 / COUNT(*), 1) AS bounce_rate_pct,
    -- Conversion rate
    ROUND(COUNT(*) FILTER (WHERE purchases > 0) * 100.0 / COUNT(*), 1) AS conversion_rate_pct,
    -- Engagement distribution
    ROUND(COUNT(*) FILTER (WHERE duration_min < 1) * 100.0 / COUNT(*), 1) AS pct_under_1min,
    ROUND(COUNT(*) FILTER (WHERE duration_min BETWEEN 1 AND 5) * 100.0 / COUNT(*), 1) AS pct_1_5min,
    ROUND(COUNT(*) FILTER (WHERE duration_min > 5) * 100.0 / COUNT(*), 1) AS pct_over_5min
FROM session_metrics
GROUP BY device_type
ORDER BY total_sessions DESC;

-- Part 2: Sessionization from raw events (30-min inactivity gap)
WITH ordered_events AS (
    SELECT
        customer_id,
        event_timestamp,
        event_type,
        LAG(event_timestamp) OVER (
            PARTITION BY customer_id ORDER BY event_timestamp
        ) AS prev_event_time,
        CASE
            WHEN EXTRACT(EPOCH FROM (
                event_timestamp - LAG(event_timestamp) OVER (
                    PARTITION BY customer_id ORDER BY event_timestamp
                )
            )) > 1800  -- 30 minutes in seconds
            OR LAG(event_timestamp) OVER (
                PARTITION BY customer_id ORDER BY event_timestamp
            ) IS NULL
            THEN 1
            ELSE 0
        END AS new_session_flag
    FROM page_events pe
    INNER JOIN sessions s ON pe.session_id = s.session_id
),
with_session_ids AS (
    SELECT
        *,
        SUM(new_session_flag) OVER (
            PARTITION BY customer_id ORDER BY event_timestamp
        ) AS computed_session_id
    FROM ordered_events
)
SELECT
    customer_id,
    computed_session_id,
    COUNT(*) AS events_in_session,
    MIN(event_timestamp) AS session_start,
    MAX(event_timestamp) AS session_end,
    EXTRACT(EPOCH FROM MAX(event_timestamp) - MIN(event_timestamp)) / 60 AS duration_min
FROM with_session_ids
GROUP BY customer_id, computed_session_id
HAVING COUNT(*) >= 2
ORDER BY customer_id, session_start;

-- EXPLANATION:
-- Part 1: Standard session metrics using pre-defined session boundaries.
-- Bounce rate is the most critical engagement metric (high = poor UX).
-- Part 2: Sessionization from raw events when session boundaries aren't predefined.
-- The technique: if the gap between events > 30 min, start a new session.
-- SUM(new_session_flag) OVER (...) creates an incrementing session ID
-- that increases by 1 each time a new session starts.
-- This is exactly how Google Analytics and Amplitude define sessions.
