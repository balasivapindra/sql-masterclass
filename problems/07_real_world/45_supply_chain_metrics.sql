-- ============================================
-- Problem 45: Supply Chain Metrics
-- Difficulty: Hard
-- Topics: Lead times, supplier reliability, fulfillment rates
-- ============================================

-- PROBLEM:
-- Build a supply chain dashboard that tracks:
-- 1. Supplier reliability scores (on-time delivery %)
-- 2. Average lead times by supplier and carrier
-- 3. Order fulfillment rates
-- 4. Shipping cost analysis

-- SCHEMA REFERENCE:
-- shipments(shipment_id, order_id, supplier_id, shipped_date, delivered_date, carrier, status, ...)
-- suppliers(supplier_id, name, country, lead_time_days, reliability_score, ...)
-- orders(order_id, order_date, total_amount, shipping_cost, ...)

-- HINT:
-- Join shipments to orders for timeline analysis.
-- Use date arithmetic for lead time calculations.

-- SOLUTION:

WITH shipment_metrics AS (
    SELECT
        sh.shipment_id,
        sh.order_id,
        s.supplier_id,
        s.name AS supplier_name,
        s.country AS supplier_country,
        s.lead_time_days AS promised_lead_time,
        sh.carrier,
        sh.status AS shipment_status,
        o.order_date,
        sh.shipped_date,
        sh.delivered_date,
        -- Actual metrics
        EXTRACT(DAY FROM sh.shipped_date - o.order_date) AS days_to_ship,
        EXTRACT(DAY FROM sh.delivered_date - sh.shipped_date) AS transit_days,
        EXTRACT(DAY FROM sh.delivered_date - o.order_date) AS total_lead_time,
        -- On-time check
        CASE
            WHEN sh.delivered_date IS NOT NULL
             AND EXTRACT(DAY FROM sh.delivered_date - o.order_date) <= s.lead_time_days
            THEN TRUE
            ELSE FALSE
        END AS is_on_time,
        o.shipping_cost
    FROM shipments sh
    INNER JOIN orders o ON sh.order_id = o.order_id
    INNER JOIN suppliers s ON sh.supplier_id = s.supplier_id
)
-- Supplier scorecard
SELECT
    supplier_name,
    supplier_country,
    promised_lead_time || ' days' AS promised_lead_time,
    COUNT(*) AS total_shipments,
    COUNT(*) FILTER (WHERE shipment_status = 'delivered') AS delivered,
    COUNT(*) FILTER (WHERE shipment_status = 'lost') AS lost,
    ROUND(AVG(total_lead_time), 1) AS avg_lead_time_days,
    ROUND(AVG(days_to_ship), 1) AS avg_days_to_ship,
    ROUND(AVG(transit_days), 1) AS avg_transit_days,
    ROUND(COUNT(*) FILTER (WHERE is_on_time) * 100.0 /
          NULLIF(COUNT(*) FILTER (WHERE delivered_date IS NOT NULL), 0), 1)
        AS on_time_delivery_pct,
    ROUND(COUNT(*) FILTER (WHERE shipment_status = 'lost') * 100.0 / COUNT(*), 2)
        AS loss_rate_pct,
    ROUND(AVG(shipping_cost), 2) AS avg_shipping_cost
FROM shipment_metrics
GROUP BY supplier_name, supplier_country, promised_lead_time
ORDER BY on_time_delivery_pct DESC NULLS LAST;

-- EXPLANATION:
-- Lead time = order date to delivery date.
-- On-time = delivered within the supplier's promised lead time.
-- Loss rate = lost shipments / total shipments.
-- Key supply chain KPIs:
--   OTIF (On Time In Full): measures both timing and completeness
--   Lead time variance: consistency matters more than average speed
--   Loss rate: anything above 2% requires investigation
-- This dashboard helps procurement teams evaluate and negotiate with suppliers.
