-- Export queries for Power BI Dashboard

-- 1. Revenue by Month
CREATE VIEW revenue_by_month AS
SELECT
    strftime('%Y-%m', order_date) AS YearMonth,
    strftime('%Y', order_date) AS Year,
    strftime('%m', order_date) AS Month,
    COUNT(DISTINCT customer_id) AS UniqueCustomers,
    COUNT(*) AS TotalOrders,
    SUM(revenue) AS TotalRevenue,
    SUM(profit) AS TotalProfit,
    AVG(revenue) AS AvgOrderValue
FROM orders
GROUP BY strftime('%Y-%m', order_date);

-- 2. Top Products
CREATE VIEW top_products AS
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.sub_category,
    COUNT(DISTINCT o.order_id) AS OrderCount,
    SUM(o.quantity) AS TotalQuantity,
    SUM(o.revenue) AS TotalRevenue,
    SUM(o.profit) AS TotalProfit
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category, p.sub_category;

-- 3. Customer Segments (RFM)
CREATE VIEW customer_segments AS
WITH rfm_base AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        c.state,
        c.signup_date,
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
        customer_name,
        city,
        state,
        signup_date,
        recency_days,
        frequency,
        monetary,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    customer_name,
    city,
    state,
    signup_date,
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
    END AS segment
FROM rfm_scores;

-- 4. Cohort Retention Data
CREATE VIEW cohort_retention AS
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
    cs.cohort_size AS CohortSize,
    ROUND(COUNT(DISTINCT CASE WHEN co.order_month = cs.cohort_month THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month0,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 1 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month1,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 2 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month2,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 3 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month3,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 6 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month6,
    ROUND(COUNT(DISTINCT CASE WHEN (CAST(substr(co.order_month, 1, 4) AS INTEGER) - CAST(substr(cs.cohort_month, 1, 4) AS INTEGER)) * 12 + (CAST(substr(co.order_month, 6, 7) AS INTEGER) - CAST(substr(cs.cohort_month, 6, 7) AS INTEGER)) = 12 THEN co.customer_id END) * 100.0 / cs.cohort_size, 1) AS Month12
FROM cohort_size cs
LEFT JOIN cohort_orders co ON cs.cohort_month = co.cohort_month
GROUP BY cs.cohort_month, cs.cohort_size
ORDER BY cs.cohort_month;

-- 5. Revenue by Category
CREATE VIEW revenue_by_category AS
SELECT
    p.category,
    p.sub_category,
    COUNT(DISTINCT o.order_id) AS OrderCount,
    SUM(o.quantity) AS TotalQuantity,
    SUM(o.revenue) AS TotalRevenue,
    SUM(o.profit) AS TotalProfit
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.category, p.sub_category;

-- 6. Revenue by State
CREATE VIEW revenue_by_state AS
SELECT
    c.state,
    c.city,
    COUNT(DISTINCT o.order_id) AS OrderCount,
    COUNT(DISTINCT c.customer_id) AS CustomerCount,
    SUM(o.revenue) AS TotalRevenue,
    SUM(o.profit) AS TotalProfit
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.state, c.city;
