-- =====================================================
-- RETAIL ANALYTICS - ADVANCED SQL ANALYSIS
-- =====================================================

-- Use the retail analytics database
-- Connect: sqlite3 data/retail_analytics.db

-- =====================================================
-- 1. REVENUE TREND ANALYSIS
-- =====================================================

-- Monthly Revenue
-- Shows revenue by month over time
SELECT
    strftime('%Y-%m', order_date) AS year_month,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(*) AS total_orders,
    SUM(revenue) AS total_revenue,
    SUM(profit) AS total_profit
FROM orders
GROUP BY strftime('%Y-%m', order_date)
ORDER BY year_month;

-- Year-over-Year Growth
-- Compare revenue between years
SELECT
    strftime('%Y', order_date) AS year,
    SUM(revenue) AS yearly_revenue,
    LAG(SUM(revenue), 1) OVER (ORDER BY strftime('%Y', order_date)) AS previous_year_revenue,
    ROUND((SUM(revenue) - LAG(SUM(revenue), 1) OVER (ORDER BY strftime('%Y', order_date))) * 100.0 /
           NULLIF(LAG(SUM(revenue), 1) OVER (ORDER BY strftime('%Y', order_date)), 0), 2) AS yoy_growth_pct
FROM orders
GROUP BY strftime('%Y', order_date)
ORDER BY year;

-- Revenue by Category
-- Breakdown by product category
SELECT
    p.category,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(o.quantity) AS total_quantity,
    ROUND(SUM(o.revenue), 2) AS total_revenue,
    ROUND(SUM(o.profit), 2) AS total_profit,
    ROUND(AVG(o.revenue), 2) AS avg_order_value
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.category
ORDER BY total_revenue DESC;

-- Revenue by Sub-Category
SELECT
    p.category,
    p.sub_category,
    ROUND(SUM(o.revenue), 2) AS total_revenue,
    COUNT(DISTINCT o.order_id) AS order_count
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.category, p.sub_category
ORDER BY p.category, total_revenue DESC;

-- =====================================================
-- 2. TOP CUSTOMERS (Window Functions)
-- =====================================================

-- Top 10 Customers by Total Revenue using DENSE_RANK
WITH customer_revenue AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        c.state,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.revenue) AS total_revenue,
        SUM(o.profit) AS total_profit,
        AVG(o.revenue) AS avg_order_value,
        MAX(o.order_date) AS last_order_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name, c.city, c.state
)
SELECT
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS rank,
    customer_id,
    customer_name,
    city,
    state,
    total_orders,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(total_profit, 2) AS total_profit,
    ROUND(avg_order_value, 2) AS avg_order_value,
    last_order_date
FROM customer_revenue
ORDER BY rank
LIMIT 10;

-- Top Customers by Order Frequency
WITH customer_frequency AS (
    SELECT
        c.customer_id,
        c.customer_name,
        COUNT(*) AS order_count,
        SUM(o.revenue) AS total_revenue
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    RANK() OVER (ORDER BY order_count DESC) AS rank,
    customer_id,
    customer_name,
    order_count,
    ROUND(total_revenue, 2) AS total_revenue
FROM customer_frequency
ORDER BY order_count DESC
LIMIT 10;

-- Customer Lifetime Value (CLV)
-- Calculate customer value over their lifetime
WITH customer_metrics AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.signup_date,
        MIN(o.order_date) AS first_purchase,
        MAX(o.order_date) AS last_purchase,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.revenue) AS total_revenue,
        SUM(o.profit) AS lifetime_profit,
        JULIANDAY(MAX(o.order_date)) - JULIANDAY(MIN(o.order_date)) AS customer_age_days
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name, c.signup_date
)
SELECT
    customer_id,
    customer_name,
    signup_date,
    first_purchase,
    last_purchase,
    total_orders,
    ROUND(total_revenue, 2) AS lifetime_value,
    ROUND(lifetime_profit, 2) AS lifetime_profit,
    ROUND(customer_age_days, 0) AS customer_age_days,
    ROUND(total_revenue / NULLIF(customer_age_days, 0) * 30, 2) AS monthly_clv
FROM customer_metrics
ORDER BY lifetime_value DESC
LIMIT 20;

-- =====================================================
-- 3. RFM SEGMENTATION
-- =====================================================

-- Calculate RFM metrics for each customer
WITH rfm_base AS (
    SELECT
        c.customer_id,
        c.customer_name,
        -- Recency: Days since last order (from latest order date)
        (JULIANDAY('2024-12-31') - JULIANDAY(MAX(o.order_date))) AS recency_days,
        -- Frequency: Total number of orders
        COUNT(DISTINCT o.order_id) AS frequency,
        -- Monetary: Total revenue
        SUM(o.revenue) AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
),
rfm_scores AS (
    SELECT
        customer_id,
        customer_name,
        recency_days,
        frequency,
        monetary,
        -- R Score: Lower is better (more recent), so we invert
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        -- F Score: Higher is better (more frequent)
        NTILE(5) OVER (ORDER BY frequency DESC) AS f_score,
        -- M Score: Higher is better (more monetary value)
        NTILE(5) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    customer_name,
    ROUND(recency_days, 0) AS recency_days,
    frequency,
    ROUND(monetary, 2) AS monetary,
    r_score,
    f_score,
    m_score,
    (r_score + f_score + m_score) AS total_rfm_score,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
        WHEN r_score >= 3 AND f_score >= 1 AND m_score >= 1 THEN 'Potential Loyalist'
        WHEN r_score >= 4 AND f_score <= 2 AND m_score <= 2 THEN 'New Customers'
        WHEN r_score >= 2 AND r_score <= 3 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'Cant Lose Them'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2 THEN 'Lost Customers'
        WHEN r_score <= 2 AND f_score >= 2 AND m_score >= 2 THEN 'Hibernating'
        ELSE 'Needs Attention'
    END AS customer_segment
FROM rfm_scores
ORDER BY total_rfm_score DESC;

-- RFM Segment Distribution
-- Count customers in each segment
WITH rfm_base AS (
    SELECT
        c.customer_id,
        (JULIANDAY('2024-12-31') - JULIANDAY(MAX(o.order_date))) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(o.revenue) AS monetary
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id
),
rfm_scores AS (
    SELECT
        customer_id,
        recency_days,
        frequency,
        monetary,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
        WHEN r_score >= 3 AND f_score >= 1 AND m_score >= 1 THEN 'Potential Loyalist'
        WHEN r_score >= 4 AND f_score <= 2 AND m_score <= 2 THEN 'New Customers'
        WHEN r_score >= 2 AND r_score <= 3 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'Cant Lose Them'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2 THEN 'Lost Customers'
        WHEN r_score <= 2 AND f_score >= 2 AND m_score >= 2 THEN 'Hibernating'
        ELSE 'Needs Attention'
    END AS customer_segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(monetary), 2) AS avg_monetary,
    ROUND(AVG(frequency), 2) AS avg_frequency
FROM rfm_scores
GROUP BY customer_segment
ORDER BY customer_count DESC;

-- =====================================================
-- 4. COHORT RETENTION ANALYSIS
-- =====================================================

-- Identify first purchase month for each customer (cohort)
WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(strftime('%Y-%m', order_date)) AS cohort_month
    FROM orders
    GROUP BY customer_id
),
cohort_orders AS (
    SELECT
        o.customer_id,
        fp.cohort_month,
        strftime('%Y-%m', o.order_date) AS order_month,
        COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN first_purchase fp ON o.customer_id = fp.customer_id
    GROUP BY o.customer_id, fp.cohort_month, strftime('%Y-%m', o.order_date)
)
SELECT
    cohort_month,
    order_month,
    cohort_month AS cohort,
    COUNT(DISTINCT customer_id) AS customers,
    SUM(orders) AS total_orders,
    -- Calculate month number (0 = first month)
    (
        (CAST(substr(order_month, 1, 4) AS INTEGER) - CAST(substr(cohort_month, 1, 4) AS INTEGER)) * 12 +
        (CAST(substr(order_month, 6, 7) AS INTEGER) - CAST(substr(cohort_month, 6, 7) AS INTEGER))
    ) AS month_number
FROM cohort_orders
GROUP BY cohort_month, order_month
ORDER BY cohort_month, order_month;

-- Cohort Retention Matrix
-- Shows retention percentage by cohort month
WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(strftime('%Y-%m', order_date)) AS cohort_month
    FROM orders
    GROUP BY customer_id
),
cohort_size AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size
    FROM first_purchase
    GROUP BY cohort_month
),
cohort_orders AS (
    SELECT
        o.customer_id,
        fp.cohort_month,
        strftime('%Y-%m', o.order_date) AS order_month
    FROM orders o
    JOIN first_purchase fp ON o.customer_id = fp.customer_id
    GROUP BY o.customer_id, fp.cohort_month, strftime('%Y-%m', o.order_date)
)
SELECT
    cs.cohort_month AS Cohort,
    cs.cohort_size AS Cohort_Size,
    ROUND(COUNT(DISTINCT CASE WHEN co.order_month = cs.cohort_month THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_0,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 1 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_1,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 2 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_2,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 3 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_3,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 6 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_6,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 12 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month_12
FROM cohort_size cs
LEFT JOIN cohort_orders co ON cs.cohort_month = co.cohort_month
GROUP BY cs.cohort_month, cs.cohort_size
ORDER BY cs.cohort_month;

-- =====================================================
-- SUMMARY KPIs
-- =====================================================

-- Overall Business KPIs
SELECT
    'Total Revenue' AS metric,
    ROUND(SUM(revenue), 2) AS value
FROM orders
UNION ALL
SELECT
    'Total Profit',
    ROUND(SUM(profit), 2)
FROM orders
UNION ALL
SELECT
    'Total Orders',
    COUNT(*)
FROM orders
UNION ALL
SELECT
    'Unique Customers',
    COUNT(DISTINCT customer_id)
FROM orders
UNION ALL
SELECT
    'Average Order Value',
    ROUND(AVG(revenue), 2)
FROM orders
UNION ALL
SELECT
    'Average Customer Lifetime Value',
    ROUND(SUM(revenue) / COUNT(DISTINCT customer_id), 2)
FROM orders;

-- Monthly KPIs with Growth
WITH monthly_metrics AS (
    SELECT
        strftime('%Y-%m', order_date) AS month,
        SUM(revenue) AS revenue,
        COUNT(*) AS orders,
        COUNT(DISTINCT customer_id) AS customers
    FROM orders
    GROUP BY strftime('%Y-%m', order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3m,
    orders,
    customers,
    ROUND(orders * 1.0 / customers, 2) AS orders_per_customer,
    ROUND(revenue / orders, 2) AS aov,
    ROUND((revenue - LAG(revenue, 1) OVER (ORDER BY month)) * 100.0 /
          NULLIF(LAG(revenue, 1) OVER (ORDER BY month), 0), 2) AS mom_growth_pct
FROM monthly_metrics
ORDER BY month;
