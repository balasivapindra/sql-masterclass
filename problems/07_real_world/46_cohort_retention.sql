-- ============================================
-- Problem 46: Cohort-Based Retention Analysis
-- Difficulty: Hard
-- Topics: Cohort analysis, retention curves, LTV estimation
-- ============================================

-- PROBLEM:
-- Build a cohort analysis that groups customers by signup quarter,
-- tracks their cumulative spending over time, and estimates
-- customer lifetime value (LTV) by cohort.

-- SCHEMA REFERENCE:
-- customers(customer_id, signup_date, ...)
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- Cohort = signup quarter. Track cumulative revenue at 30, 60, 90, 180, 365 days.

-- SOLUTION:

WITH customer_cohorts AS (
    SELECT
        customer_id,
        signup_date,
        DATE_TRUNC('quarter', signup_date)::date AS cohort_quarter
    FROM customers
),
cohort_revenue AS (
    SELECT
        cc.cohort_quarter,
        cc.customer_id,
        SUM(o.total_amount) AS total_spent,
        COUNT(o.order_id) AS total_orders,
        MIN(o.order_date) AS first_order,
        MAX(o.order_date) AS last_order,
        -- Revenue at different time horizons
        SUM(o.total_amount) FILTER (
            WHERE o.order_date <= cc.signup_date + INTERVAL '30 days'
        ) AS rev_30d,
        SUM(o.total_amount) FILTER (
            WHERE o.order_date <= cc.signup_date + INTERVAL '90 days'
        ) AS rev_90d,
        SUM(o.total_amount) FILTER (
            WHERE o.order_date <= cc.signup_date + INTERVAL '180 days'
        ) AS rev_180d,
        SUM(o.total_amount) FILTER (
            WHERE o.order_date <= cc.signup_date + INTERVAL '365 days'
        ) AS rev_365d
    FROM customer_cohorts cc
    LEFT JOIN orders o ON cc.customer_id = o.customer_id
                      AND o.status = 'delivered'
    GROUP BY cc.cohort_quarter, cc.customer_id
)
SELECT
    TO_CHAR(cohort_quarter, 'YYYY "Q"Q') AS cohort,
    COUNT(*) AS cohort_size,
    COUNT(*) FILTER (WHERE total_orders > 0) AS buyers,
    ROUND(COUNT(*) FILTER (WHERE total_orders > 0) * 100.0 / COUNT(*), 1)
        AS conversion_pct,
    ROUND(AVG(total_orders) FILTER (WHERE total_orders > 0), 1) AS avg_orders_per_buyer,
    -- Cumulative LTV at different horizons
    ROUND(COALESCE(SUM(rev_30d), 0) / COUNT(*), 2) AS ltv_30d,
    ROUND(COALESCE(SUM(rev_90d), 0) / COUNT(*), 2) AS ltv_90d,
    ROUND(COALESCE(SUM(rev_180d), 0) / COUNT(*), 2) AS ltv_180d,
    ROUND(COALESCE(SUM(rev_365d), 0) / COUNT(*), 2) AS ltv_365d,
    -- Revenue per buyer (not per signup)
    ROUND(AVG(total_spent) FILTER (WHERE total_spent > 0), 2) AS avg_revenue_per_buyer,
    -- Repeat purchase rate
    ROUND(COUNT(*) FILTER (WHERE total_orders >= 2) * 100.0 /
          NULLIF(COUNT(*) FILTER (WHERE total_orders > 0), 0), 1)
        AS repeat_purchase_pct
FROM cohort_revenue
GROUP BY cohort_quarter
ORDER BY cohort_quarter;

-- EXPLANATION:
-- LTV (Lifetime Value) = total revenue / total customers in cohort.
-- We measure at 30/90/180/365 day horizons to see revenue accumulation curves.
-- FILTER (WHERE order_date <= signup + interval) limits to the time window.
-- LTV helps answer: "How much revenue will a customer generate over time?"
-- Comparing cohorts reveals if product/marketing changes improved customer quality.
-- Repeat purchase rate is a leading indicator of long-term retention.
-- LTV/CAC ratio (LTV / Customer Acquisition Cost) should be > 3 for healthy business.
