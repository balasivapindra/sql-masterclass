-- ============================================
-- Problem 44: Fraud Detection
-- Difficulty: Hard
-- Topics: Anomaly detection, velocity checks, pattern matching
-- ============================================

-- PROBLEM:
-- Build SQL-based fraud detection rules that identify suspicious orders:
-- 1. Unusual order velocity (many orders in short time)
-- 2. Orders significantly above customer's normal spending
-- 3. Multiple orders from different channels in the same hour
-- 4. New customers with suspiciously high first orders

-- SCHEMA REFERENCE:
-- orders(order_id, customer_id, order_date, total_amount, status, channel, payment_method, ...)
-- customers(customer_id, signup_date, tier, ...)

-- HINT:
-- Use window functions to compare each order to the customer's history.
-- LAG for time between orders, AVG for spending patterns.

-- SOLUTION:

WITH order_analysis AS (
    SELECT
        o.order_id,
        o.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.signup_date,
        o.order_date,
        o.total_amount,
        o.channel,
        o.payment_method,
        -- Time since previous order
        LAG(o.order_date) OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS prev_order_date,
        EXTRACT(EPOCH FROM o.order_date - LAG(o.order_date) OVER (
            PARTITION BY o.customer_id ORDER BY o.order_date
        )) / 60 AS minutes_since_last_order,
        -- Customer's historical average
        AVG(o.total_amount) OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS historical_avg,
        STDDEV(o.total_amount) OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS historical_stddev,
        -- Order sequence
        ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date) AS order_num,
        -- Orders in same hour
        COUNT(*) OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date
            RANGE BETWEEN INTERVAL '1 hour' PRECEDING AND CURRENT ROW
        ) AS orders_in_last_hour,
        -- Different channels in same day
        COUNT(DISTINCT o.channel) OVER (
            PARTITION BY o.customer_id, o.order_date::date
        ) AS channels_same_day
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.status NOT IN ('cancelled')
),
fraud_flags AS (
    SELECT
        *,
        -- Flag 1: Velocity - multiple orders within 10 minutes
        CASE WHEN minutes_since_last_order < 10 THEN 1 ELSE 0 END AS flag_velocity,
        -- Flag 2: Amount anomaly - order > 3 standard deviations from historical mean
        CASE WHEN order_num > 3
              AND total_amount > historical_avg + 3 * COALESCE(historical_stddev, 0)
             THEN 1 ELSE 0 END AS flag_amount_anomaly,
        -- Flag 3: Suspicious new customer - first order > $500, signed up today
        CASE WHEN order_num = 1
              AND total_amount > 500
              AND signup_date >= CURRENT_DATE - INTERVAL '1 day'
             THEN 1 ELSE 0 END AS flag_new_high_value,
        -- Flag 4: Multi-channel same day
        CASE WHEN channels_same_day >= 2 THEN 1 ELSE 0 END AS flag_multi_channel,
        -- Flag 5: Too many orders in one hour
        CASE WHEN orders_in_last_hour >= 3 THEN 1 ELSE 0 END AS flag_burst
    FROM order_analysis
)
SELECT
    order_id,
    customer,
    order_date,
    total_amount,
    channel,
    payment_method,
    order_num,
    ROUND(COALESCE(historical_avg, 0), 2) AS hist_avg,
    flag_velocity + flag_amount_anomaly + flag_new_high_value +
        flag_multi_channel + flag_burst AS total_flags,
    CASE
        WHEN flag_velocity + flag_amount_anomaly + flag_new_high_value +
             flag_multi_channel + flag_burst >= 3 THEN 'HIGH RISK'
        WHEN flag_velocity + flag_amount_anomaly + flag_new_high_value +
             flag_multi_channel + flag_burst >= 2 THEN 'MEDIUM RISK'
        WHEN flag_velocity + flag_amount_anomaly + flag_new_high_value +
             flag_multi_channel + flag_burst >= 1 THEN 'LOW RISK'
        ELSE 'CLEAR'
    END AS risk_level,
    ARRAY_REMOVE(ARRAY[
        CASE WHEN flag_velocity = 1 THEN 'Rapid orders' END,
        CASE WHEN flag_amount_anomaly = 1 THEN 'Amount anomaly' END,
        CASE WHEN flag_new_high_value = 1 THEN 'New high-value' END,
        CASE WHEN flag_multi_channel = 1 THEN 'Multi-channel' END,
        CASE WHEN flag_burst = 1 THEN 'Burst activity' END
    ], NULL) AS flags
FROM fraud_flags
WHERE flag_velocity + flag_amount_anomaly + flag_new_high_value +
      flag_multi_channel + flag_burst > 0
ORDER BY total_flags DESC, total_amount DESC;

-- EXPLANATION:
-- Multiple fraud indicators are combined into a risk score.
-- Window functions provide real-time customer history without separate lookups.
-- 3-sigma rule: values > 3 standard deviations from mean are extreme outliers.
-- ARRAY_REMOVE(..., NULL) creates a clean list of triggered flags.
-- In production, this would be a real-time query running against each new order,
-- with results feeding into a fraud review queue.
-- Machine learning models (Python) would complement these rule-based checks.

