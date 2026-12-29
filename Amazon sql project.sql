use amazon;

select customer_id, count(*) as total from customers group by customer_id having count(*) > 1;

describe customers;
DESCRIBE orders;
DESCRIBE order_items;
DESCRIBE products;
DESCRIBE sellers;
DESCRIBE order_payments;


-- Q1 Find the total number of orders fulfilled by each seller state. 
SELECT seller_state,sum(order_item_id) as total_order FROM order_items 
join sellers using(seller_id) 
group by seller_state;

-- Q2 For each product category, calculate the cumulative revenue generated as orders come in over time.
SELECT
    product_category_name,
    DATE(order_purchase_timestamp) AS order_date,
    SUM(price) AS daily_revenue
FROM orders 
JOIN order_items USING(order_id)
JOIN products USING(product_id)
GROUP BY
    product_category_name,
    DATE(order_purchase_timestamp)
ORDER BY
    product_category_name,
    order_date;
    
 -- Q3 Which payment method do customers use the most, and what is the average order value for each payment type? 
  SELECT 
    payment_type, round(avg(payment_value),2) as  payment_value
FROM
    amazon.order_payments
    group by payment_type
    order by payment_value desc ;
    
 -- Q4  Find the customer who has spent the most money across all their orders.
  SELECT
    customer_id,
    customer_unique_id,
    SUM(price) AS total_spent
FROM customers 
JOIN orders USING(customer_id)
JOIN order_items USING(order_id)
GROUP BY
    customer_id,
    customer_unique_id
ORDER BY total_spent DESC
LIMIT 1;

-- Q5  Find the average review score for each product category. 
SELECT 
    product_category_name,
    ROUND(AVG(review_score), 2) AS avg_review
FROM
    products
        JOIN
    order_items USING (product_id)
        JOIN
    order_reviews USING (order_id)
GROUP BY product_category_name;

-- Q6--Find the total number of orders placed by each customer, broken down by the state they live in. 
SELECT customer_state, sum(order_item_id) as total_order FROM amazon.customers
JOIN ORDERS USING (customer_id)
join order_items using (order_id)
group by customer_state
order by total_order desc;

-- Q7. Identify sellers who registered on the platform but have never fulfilled a single order.
SELECT seller_id  FROM order_items 
join sellers using(seller_id) 
where order_id is null
;

-- Q.8--Find the top 5 product categories by total revenue.
SELECT
    product_category_name,
    ROUND(SUM(price), 2) AS total_revenue
FROM products
JOIN order_items USING(product_id)
GROUP BY product_category_name
ORDER BY total_revenue DESC
LIMIT 5;

-- Q9--Find the median delivery time (in days) between order placement and actual delivery. 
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

-- Q10 Find all products that have never been ordered. 
SELECT
    product_id,
    product_category_name
FROM products 
LEFT JOIN order_items 
USING(product_id)
WHERE order_id IS NULL;

-- Q11 Find sellers who have fulfilled more orders than the average seller on the platform. 
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM sellers s
JOIN order_items oi USING(seller_id)
GROUP BY
    s.seller_id,
    s.seller_city,
    s.seller_state
HAVING COUNT(DISTINCT oi.order_id) >
(
    SELECT AVG(order_count)
    FROM
    (
        SELECT
            COUNT(DISTINCT order_id) AS order_count
        FROM order_items
        GROUP BY seller_id
    ) AS avg_orders
)
ORDER BY total_orders DESC;

-- Q12. Find which Brazilian states have the highest average customer review score for orders delivered there.
SELECT
    c.customer_state,
    ROUND(AVG(r.review_score),2) AS avg_review_score,
    COUNT(r.review_id) AS total_reviews
FROM customers c
JOIN orders USING(customer_id)
JOIN order_reviews r USING(order_id)
GROUP BY c.customer_state
ORDER BY avg_review_score DESC;

-- Q13. Identify customers who have placed orders but never left a review.
SELECT
    c.customer_id,
    c.customer_unique_id,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o USING(customer_id)
LEFT JOIN order_reviews r USING(order_id)
WHERE r.review_id IS NULL
GROUP BY
    c.customer_id,
    c.customer_unique_id;
    
-- Q14. Find the month with the highest number of orders placed across the entire platform. 
    SELECT
    MONTHNAME(order_purchase_timestamp) AS month,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY MONTH(order_purchase_timestamp),
         MONTHNAME(order_purchase_timestamp)
ORDER BY total_orders DESC
LIMIT 1;

