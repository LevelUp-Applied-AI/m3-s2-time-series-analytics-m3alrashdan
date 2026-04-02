-- Growth Analysis: Month-over-month and quarter-over-quarter revenue and order growth

-- Monthly revenue and order volume with MoM growth
WITH monthly_stats AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS month,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.quantity * oi.unit_price)::numeric, 0) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY DATE_TRUNC('month', o.order_date)
),

monthly_growth AS (
    SELECT
        month,
        order_count,
        revenue,
        LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue,
        LAG(order_count) OVER (ORDER BY month) AS prev_month_orders,
        ROUND((revenue - LAG(revenue) OVER (ORDER BY month)) * 100.0 /
              NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 1) AS revenue_growth_pct,
        ROUND((order_count - LAG(order_count) OVER (ORDER BY month)) * 100.0 /
              NULLIF(LAG(order_count) OVER (ORDER BY month), 0), 1) AS order_growth_pct,
        SUM(revenue) OVER (ORDER BY month) AS running_total_revenue
    FROM monthly_stats
),

-- Quarterly revenue with QoQ growth
quarterly_stats AS (
    SELECT
        DATE_TRUNC('quarter', o.order_date) AS quarter,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.quantity * oi.unit_price)::numeric, 0) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY DATE_TRUNC('quarter', o.order_date)
),

quarterly_growth AS (
    SELECT
        quarter,
        order_count,
        revenue,
        LAG(revenue) OVER (ORDER BY quarter) AS prev_quarter_revenue,
        ROUND((revenue - LAG(revenue) OVER (ORDER BY quarter)) * 100.0 /
              NULLIF(LAG(revenue) OVER (ORDER BY quarter), 0), 1) AS qoq_revenue_growth_pct,
        LEAD(revenue) OVER (ORDER BY quarter) AS next_quarter_revenue
    FROM quarterly_stats
)

-- Output 1: Monthly growth
SELECT
    'MONTHLY' AS period_type,
    month::date AS period,
    order_count,
    revenue,
    revenue_growth_pct AS growth_pct,
    order_growth_pct AS order_growth_pct,
    running_total_revenue
FROM monthly_growth
UNION ALL
-- Output 2: Quarterly growth
SELECT
    'QUARTERLY' AS period_type,
    quarter::date AS period,
    order_count,
    revenue,
    qoq_revenue_growth_pct AS growth_pct,
    NULL AS order_growth_pct,
    NULL AS running_total_revenue
FROM quarterly_growth
ORDER BY period_type, period;
