-- Trend Analysis: Moving averages of daily revenue and order count

WITH daily_stats AS (
    SELECT
        o.order_date::date AS day,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.quantity * oi.unit_price)::numeric, 0) AS revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY o.order_date::date
)

SELECT
    day,
    order_count,
    revenue,
    ROUND(AVG(revenue) OVER (
        ORDER BY day
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 0) AS revenue_7day_avg,
    ROUND(AVG(revenue) OVER (
        ORDER BY day
        ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
    ), 0) AS revenue_30day_avg,
    ROUND(AVG(order_count) OVER (
        ORDER BY day
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 1) AS orders_7day_avg
FROM daily_stats
ORDER BY day;
