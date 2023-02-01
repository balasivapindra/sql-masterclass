-- ============================================
-- Problem 40: Customer Segmentation (RFM)
-- Difficulty: Hard
-- Topics: RFM analysis, scoring, behavioral segmentation
-- ============================================

-- PROBLEM:
-- Implement RFM (Recency, Frequency, Monetary) segmentation to classify
-- customers into actionable groups: Champions, Loyal, At Risk, Lost, etc.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, tier, ...)
-- orders(order_id, customer_id, order_date, total_amount, status, ...)

-- HINT:
-- R = days since last purchase. F = number of purchases. M = total spent.
-- Score each 1-5 using NTILE, then combine into segments.

-- SOLUTION:
WITH rfm_raw AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer,
        c.email,
        EXTRACT(DAY FROM NOW() - MAX(o.order_date)) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(o.total_amount) AS monetary
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.status = 'delivered'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email
),
rfm_scored AS (
    SELECT
        *,
        -- Score 1-5 (5 = best). NTILE splits into equal groups.
        NTILE(5) OVER (ORDER BY recency_days DESC)  AS r_score,  -- lower recency = better
        NTILE(5) OVER (ORDER BY frequency ASC)       AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)         AS m_score
    FROM rfm_raw
),
rfm_segmented AS (
    SELECT
        *,
        r_score * 100 + f_score * 10 + m_score AS rfm_combined,
        CASE
            -- Champions: bought recently, buy often, spend a lot
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            -- Loyal: good frequency and monetary
            WHEN f_score >= 4 AND m_score >= 3 THEN 'Loyal Customers'
            -- Potential Loyalist: recent, moderate frequency
            WHEN r_score >= 4 AND f_score >= 2 THEN 'Potential Loyalists'
            -- New Customers: recent but low frequency
            WHEN r_score >= 4 AND f_score = 1 THEN 'New Customers'
            -- At Risk: used to be active, declining
            WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
            -- Can't Lose: high value but haven't bought recently
            WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4 THEN 'Can''t Lose'
            -- Hibernating: low across the board
            WHEN r_score <= 2 AND f_score <= 2 THEN 'Hibernating'
            -- About to Sleep: moderate but declining
            WHEN r_score = 3 AND f_score <= 2 THEN 'About to Sleep'
            -- Need Attention: moderate across all
            ELSE 'Need Attention'
        END AS segment
    FROM rfm_scored
)
-- Segment summary
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(recency_days), 0) AS avg_recency_days,
    ROUND(AVG(frequency), 1) AS avg_frequency,
    ROUND(AVG(monetary), 2) AS avg_monetary,
    ROUND(SUM(monetary), 2) AS total_revenue,
    ROUND(AVG(r_score), 1) AS avg_r,
    ROUND(AVG(f_score), 1) AS avg_f,
    ROUND(AVG(m_score), 1) AS avg_m
FROM rfm_segmented
GROUP BY segment
ORDER BY avg_monetary DESC;

-- Individual customer list (uncomment to see):
-- SELECT customer, email, segment, r_score, f_score, m_score, recency_days, frequency, monetary
-- FROM rfm_segmented ORDER BY segment, monetary DESC;

-- EXPLANATION:
-- RFM is the gold standard for customer segmentation:
--   R (Recency): How recently did they purchase? (lower = better)
--   F (Frequency): How often do they purchase? (higher = better)
--   M (Monetary): How much do they spend? (higher = better)
-- NTILE(5) creates quintiles (5 equal groups) for each metric.
-- The CASE statement maps score combinations to business-meaningful segments.
-- Action items by segment:
--   Champions -> Reward them, ask for reviews, early access
--   At Risk -> Send re-engagement campaigns, discounts
--   New Customers -> Onboarding emails, recommend popular products
--   Hibernating -> Win-back campaigns or accept churn
