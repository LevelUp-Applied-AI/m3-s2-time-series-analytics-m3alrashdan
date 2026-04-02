-- Cohort Analysis: Customer retention by first-purchase cohort

-- Step 1: First purchase date per customer
WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_order_date,
        DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM orders
    WHERE status = 'completed'
    GROUP BY customer_id
),

-- Step 2: All subsequent purchases with days since first purchase
customer_orders AS (
    SELECT
        fp.customer_id,
        fp.cohort_month,
        fp.first_order_date,
        o.order_date,
        (o.order_date - fp.first_order_date) AS days_since_first
    FROM first_purchase fp
    JOIN orders o ON fp.customer_id = o.customer_id
    WHERE o.status = 'completed'
      AND o.order_date > fp.first_order_date
),

-- Step 3: Flag repeat purchases within 30, 60, 90 days
retention_flags AS (
    SELECT
        fp.customer_id,
        fp.cohort_month,
        MAX(CASE WHEN co.days_since_first <= 30 THEN 1 ELSE 0 END) AS repeat_30,
        MAX(CASE WHEN co.days_since_first <= 60 THEN 1 ELSE 0 END) AS repeat_60,
        MAX(CASE WHEN co.days_since_first <= 90 THEN 1 ELSE 0 END) AS repeat_90
    FROM first_purchase fp
    LEFT JOIN customer_orders co ON fp.customer_id = co.customer_id
    GROUP BY fp.customer_id, fp.cohort_month
),

-- Step 4: Cohort sizes
cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size
    FROM first_purchase
    GROUP BY cohort_month
)

-- Step 5: Retention rates by cohort
SELECT
    cs.cohort_month,
    cs.cohort_size,
    SUM(rf.repeat_30) AS retained_30,
    ROUND(SUM(rf.repeat_30) * 100.0 / cs.cohort_size, 1) AS retention_30_pct,
    SUM(rf.repeat_60) AS retained_60,
    ROUND(SUM(rf.repeat_60) * 100.0 / cs.cohort_size, 1) AS retention_60_pct,
    SUM(rf.repeat_90) AS retained_90,
    ROUND(SUM(rf.repeat_90) * 100.0 / cs.cohort_size, 1) AS retention_90_pct,
    RANK() OVER (ORDER BY ROUND(SUM(rf.repeat_90) * 100.0 / cs.cohort_size, 1) DESC) AS retention_rank
FROM cohort_sizes cs
JOIN retention_flags rf ON cs.cohort_month = rf.cohort_month
GROUP BY cs.cohort_month, cs.cohort_size
ORDER BY cs.cohort_month;
