-- ============================================
-- Problem 43: A/B Test Analysis
-- Difficulty: Hard
-- Topics: Statistical testing, conversion rates, significance
-- ============================================

-- PROBLEM:
-- Analyze A/B test results: compare conversion rates between variants,
-- calculate confidence intervals, and determine statistical significance.

-- SCHEMA REFERENCE:
-- ab_tests(test_id, test_name, start_date, end_date, status, ...)
-- ab_test_assignments(assignment_id, test_id, customer_id, variant,
--                     assigned_at, converted, conversion_at, revenue, ...)

-- HINT:
-- Conversion rate = conversions / total assigned.
-- For significance: compute standard error and z-score.

-- SOLUTION:
WITH test_metrics AS (
    SELECT
        t.test_id,
        t.test_name,
        t.status,
        a.variant,
        COUNT(*) AS total_users,
        SUM(CASE WHEN a.converted THEN 1 ELSE 0 END) AS conversions,
        ROUND(AVG(CASE WHEN a.converted THEN 1.0 ELSE 0.0 END) * 100, 2) AS conversion_rate,
        ROUND(AVG(a.revenue), 2) AS avg_revenue_per_user,
        ROUND(SUM(a.revenue), 2) AS total_revenue,
        ROUND(AVG(a.revenue) FILTER (WHERE a.converted), 2) AS avg_revenue_per_conversion
    FROM ab_tests t
    INNER JOIN ab_test_assignments a ON t.test_id = a.test_id
    GROUP BY t.test_id, t.test_name, t.status, a.variant
),
control_metrics AS (
    SELECT * FROM test_metrics WHERE variant = 'control'
),
comparisons AS (
    SELECT
        tm.test_id,
        tm.test_name,
        tm.variant,
        tm.total_users,
        tm.conversions,
        tm.conversion_rate,
        tm.avg_revenue_per_user,
        cm.conversion_rate AS control_rate,
        tm.conversion_rate - cm.conversion_rate AS rate_diff,
        -- Relative uplift
        ROUND((tm.conversion_rate - cm.conversion_rate) / NULLIF(cm.conversion_rate, 0) * 100, 1)
            AS relative_uplift_pct,
        -- Standard error of the difference
        SQRT(
            (cm.conversion_rate / 100 * (1 - cm.conversion_rate / 100)) / cm.total_users +
            (tm.conversion_rate / 100 * (1 - tm.conversion_rate / 100)) / tm.total_users
        ) * 100 AS standard_error,
        -- Z-score
        CASE
            WHEN SQRT(
                (cm.conversion_rate / 100 * (1 - cm.conversion_rate / 100)) / cm.total_users +
                (tm.conversion_rate / 100 * (1 - tm.conversion_rate / 100)) / tm.total_users
            ) > 0
            THEN (tm.conversion_rate - cm.conversion_rate) / 100 /
                 SQRT(
                    (cm.conversion_rate / 100 * (1 - cm.conversion_rate / 100)) / cm.total_users +
                    (tm.conversion_rate / 100 * (1 - tm.conversion_rate / 100)) / tm.total_users
                 )
            ELSE 0
        END AS z_score
    FROM test_metrics tm
    INNER JOIN control_metrics cm ON tm.test_id = cm.test_id
)
SELECT
    test_name,
    variant,
    total_users,
    conversions,
    conversion_rate || '%' AS conversion_rate,
    control_rate || '%' AS control_rate,
    ROUND(rate_diff, 2) || ' pp' AS rate_difference,
    relative_uplift_pct || '%' AS relative_uplift,
    ROUND(z_score, 2) AS z_score,
    CASE
        WHEN ABS(z_score) >= 2.576 THEN 'Significant (99%)'
        WHEN ABS(z_score) >= 1.960 THEN 'Significant (95%)'
        WHEN ABS(z_score) >= 1.645 THEN 'Significant (90%)'
        ELSE 'Not Significant'
    END AS significance,
    CASE
        WHEN variant = 'control' THEN 'Baseline'
        WHEN z_score >= 1.96 AND rate_diff > 0 THEN 'WINNER - Ship It'
        WHEN z_score <= -1.96 THEN 'LOSER - Do Not Ship'
        ELSE 'Inconclusive - Need More Data'
    END AS recommendation
FROM comparisons
ORDER BY test_id, variant;

-- EXPLANATION:
-- Conversion rate = conversions / total * 100.
-- Standard error = sqrt(p1*(1-p1)/n1 + p2*(1-p2)/n2) for two proportions.
-- Z-score = (rate_diff) / standard_error. A z-score of 1.96 = 95% confidence.
-- pp = percentage points (absolute difference, not relative).
-- Relative uplift = (treatment - control) / control * 100.
-- At 95% significance (z >= 1.96), there's only a 5% chance the result is random.
-- This is the same statistical test used by Optimizely, Google Optimize, etc.
