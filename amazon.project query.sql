use amazon;
show tables;
select customer_id, count(*) as total from customers group by customer_id having count(*) > 1;
select order_id, count(*) as total from orders group by order_id having count(*) > 1;

select order_id, order_item_id, count(*)
 as total from order_items 
 group by order_id, order_item_id having count(*) > 1;
 
 SELECT
    COUNT(*) AS total_rows,
    SUM(customer_id IS NULL) AS missing_customer_id,
    SUM(customer_city IS NULL) AS missing_city,
    SUM(customer_state IS NULL) AS missing_state
FROM customers;


USE amazon;

WITH daily_revenue AS (
    SELECT
        COALESCE(
            pct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,

        DATE(o.order_purchase_timestamp) AS order_date,

        YEAR(o.order_purchase_timestamp) AS order_year,
        MONTH(o.order_purchase_timestamp) AS order_month,

        SUM(oi.price) AS daily_revenue

    FROM orders o

    JOIN order_items oi
        ON o.order_id = oi.order_id

    JOIN products p
        ON oi.product_id = p.product_id

    LEFT JOIN product_category_name_translation pct
        ON p.product_category_name = pct.product_category_name

    WHERE o.order_purchase_timestamp IS NOT NULL

    GROUP BY
        COALESCE(
            pct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ),
        DATE(o.order_purchase_timestamp),
        YEAR(o.order_purchase_timestamp),
        MONTH(o.order_purchase_timestamp)
)

SELECT
    product_category,
    order_date,
    daily_revenue,

    SUM(daily_revenue) OVER (
        PARTITION BY product_category, order_year, order_month
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_revenue

FROM daily_revenue

ORDER BY
    product_category,
    order_date;

SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(payment_value) AS total_payment,
    ROUND(
        SUM(payment_value) / COUNT(DISTINCT order_id),
        2
    ) AS average_order_value

FROM order_payments

GROUP BY payment_type

ORDER BY total_orders DESC;


USE amazon;

SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(op.payment_value), 2) AS total_spent

FROM customers c

JOIN orders o
    ON c.customer_id = o.customer_id

JOIN order_payments op
    ON o.order_id = op.order_id

GROUP BY
    c.customer_unique_id,
    c.customer_city,
    c.customer_state

ORDER BY total_spent DESC

LIMIT 1;


SELECT
    p.product_category_name AS product_category,
    ROUND(AVG(r.review_score), 2) AS average_review_score,
    COUNT(DISTINCT r.review_id) AS total_reviews
FROM order_reviews r
JOIN order_items oi
    ON r.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
WHERE p.product_category_name IS NOT NULL
  AND r.review_score IS NOT NULL
GROUP BY p.product_category_name
ORDER BY average_review_score ASC;
USE amazon;

WITH category_reviews AS (
    SELECT DISTINCT
        r.review_id,
        r.order_id,
        r.review_score,
        p.product_category_name
    FROM order_reviews r
    JOIN order_items oi
        ON r.order_id = oi.order_id
    JOIN products p
        ON oi.product_id = p.product_id
    WHERE p.product_category_name IS NOT NULL
      AND r.review_score IS NOT NULL
)

SELECT
    product_category_name AS product_category,
    ROUND(AVG(review_score), 2) AS average_review_score,
    COUNT(DISTINCT review_id) AS total_reviews
FROM category_reviews
GROUP BY product_category_name
ORDER BY average_review_score ASC;

USE amazon;

SELECT
    c.customer_unique_id,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_unique_id,
    c.customer_state
ORDER BY
    c.customer_state ASC,
    total_orders DESC;
    
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS total_customers
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC;


USE amazon;

SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state
FROM sellers s
LEFT JOIN order_items oi
    ON s.seller_id = oi.seller_id
WHERE oi.seller_id IS NULL
ORDER BY s.seller_state, s.seller_city;


SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state
FROM sellers s
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.seller_id = s.seller_id
);


USE amazon;

SELECT
    COALESCE(
        pct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation pct
    ON p.product_category_name = pct.product_category_name
GROUP BY
    COALESCE(
        pct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    )
ORDER BY total_revenue DESC
LIMIT 5;



WITH delivery_times AS (
    SELECT
        order_id,
        DATEDIFF(
            order_delivered_customer_date,
            order_purchase_timestamp
        ) AS delivery_days
    FROM orders
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp IS NOT NULL
      AND order_delivered_customer_date IS NOT NULL
),
ranked_delivery AS (
    SELECT
        delivery_days,
        ROW_NUMBER() OVER (
            ORDER BY delivery_days
        ) AS row_num,
        COUNT(*) OVER () AS total_rows
    FROM delivery_times
)
SELECT
    ROUND(AVG(delivery_days), 2) AS median_delivery_days
FROM ranked_delivery
WHERE row_num IN (
    FLOOR((total_rows + 1) / 2),
    FLOOR((total_rows + 2) / 2)
);
USE amazon;

SELECT
    p.product_id,
    p.product_category_name
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_category_name;

USE amazon;

SELECT
    p.product_id,
    p.product_category_name
FROM products p
LEFT JOIN order_items oi
    ON p.product_id = oi.product_id
WHERE oi.product_id IS NULL
ORDER BY p.product_category_name;

USE amazon;

WITH seller_order_counts AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM sellers s
    LEFT JOIN order_items oi
        ON s.seller_id = oi.seller_id
    LEFT JOIN orders o
        ON oi.order_id = o.order_id
        AND o.order_status = 'delivered'
    GROUP BY
        s.seller_id,
        s.seller_city,
        s.seller_state
),
seller_average AS (
    SELECT
        seller_id,
        seller_city,
        seller_state,
        total_orders,
        AVG(total_orders) OVER () AS average_seller_orders
    FROM seller_order_counts
)
SELECT
    seller_id,
    seller_city,
    seller_state,
    total_orders,
    ROUND(average_seller_orders, 2) AS platform_average
FROM seller_average
WHERE total_orders > average_seller_orders
ORDER BY total_orders DESC;

USE amazon;

SELECT
    c.customer_state,
    ROUND(AVG(r.review_score), 2) AS average_review_score,
    COUNT(DISTINCT r.review_id) AS total_reviews,
    COUNT(DISTINCT o.order_id) AS total_delivered_orders
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN order_reviews r
    ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND r.review_score IS NOT NULL
GROUP BY
    c.customer_state
ORDER BY
    average_review_score DESC;
    
USE amazon;

SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
LEFT JOIN order_reviews r
    ON o.order_id = r.order_id
WHERE r.review_id IS NULL
GROUP BY
    c.customer_unique_id,
    c.customer_city,
    c.customer_state
HAVING COUNT(DISTINCT o.order_id) > 0
ORDER BY total_orders DESC;

USE amazon;

SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE NOT EXISTS (
    SELECT 1
    FROM orders o2
    JOIN order_reviews r
        ON o2.order_id = r.order_id
    WHERE o2.customer_id = c.customer_id
)
GROUP BY
    c.customer_unique_id,
    c.customer_city,
    c.customer_state
ORDER BY total_orders DESC;

USE amazon;

SELECT
    MONTHNAME(order_purchase_timestamp) AS order_month,
    COUNT(DISTINCT order_id) AS total_orders
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY
    MONTH(order_purchase_timestamp),
    MONTHNAME(order_purchase_timestamp)
ORDER BY
    total_orders DESC
LIMIT 1;

SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT order_id) AS total_orders
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m')
ORDER BY total_orders DESC
LIMIT 1;

show tables;
describe customers;
DESCRIBE orders;
DESCRIBE order_items;
DESCRIBE products;
DESCRIBE sellers;
DESCRIBE order_payments;

SELECT *
FROM customers
WHERE customer_id IS NULL
   OR customer_unique_id IS NULL
   OR customer_city IS NULL
   OR customer_state IS NULL;
   
SELECT *
FROM orders
WHERE order_id IS NULL
   OR customer_id IS NULL
   OR order_purchase_timestamp IS NULL;
   
SELECT
    customer_id,
    COUNT(*) AS duplicate_count
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT
    product_id,
    COUNT(*) AS duplicate_count
FROM products
GROUP BY product_id
HAVING COUNT(*) > 1;

