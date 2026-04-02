-- Combined Analysis: Multiple window functions in single queries

-- Query 1: Monthly revenue by category with revenue share and MoM growth
WITH category_monthly AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS month,
        p.category,
        ROUND(SUM(oi.quantity * oi.unit_price)::numeric, 0) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE o.status = 'completed'
    GROUP BY DATE_TRUNC('month', o.order_date), p.category
)

SELECT
    month::date,
    category,
    revenue,
    ROUND(revenue * 100.0 / SUM(revenue) OVER (PARTITION BY month), 1) AS revenue_share_pct,
    LAG(revenue) OVER (PARTITION BY category ORDER BY month) AS prev_month_revenue,
    ROUND((revenue - LAG(revenue) OVER (PARTITION BY category ORDER BY month)) * 100.0 /
          NULLIF(LAG(revenue) OVER (PARTITION BY category ORDER BY month), 0), 1) AS mom_growth_pct,
    RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS category_rank
FROM category_monthly
ORDER BY month, category_rank;


-- Query 2: Cohort retention with period-over-period change
WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_order_date,
        DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM orders
    WHERE status = 'completed'
    GROUP BY customer_id
),
retention_flags AS (
    SELECT
        fp.customer_id,
        fp.cohort_month,
        MAX(CASE WHEN (o.order_date - fp.first_order_date) BETWEEN 1 AND 90 THEN 1 ELSE 0 END) AS repeat_90
    FROM first_purchase fp
    LEFT JOIN orders o ON fp.customer_id = o.customer_id AND o.status = 'completed'
    GROUP BY fp.customer_id, fp.cohort_month
),
cohort_retention AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size,
        SUM(repeat_90) AS retained_90,
        ROUND(SUM(repeat_90) * 100.0 / COUNT(*), 1) AS retention_90_pct
    FROM retention_flags
    GROUP BY cohort_month
)
SELECT
    cohort_month::date,
    cohort_size,
    retention_90_pct,
    LAG(retention_90_pct) OVER (ORDER BY cohort_month) AS prev_cohort_retention,
    ROUND(retention_90_pct - LAG(retention_90_pct) OVER (ORDER BY cohort_month), 1) AS retention_change,
    RANK() OVER (ORDER BY retention_90_pct DESC) AS retention_rank,
    SUM(cohort_size) OVER (ORDER BY cohort_month) AS cumulative_customers
FROM cohort_retention
ORDER BY cohort_month;
