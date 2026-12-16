-- P02 | SQL analytics and revision queries
-- All queries are read-only. Run individual statements in pgAdmin.
-- Results differ between the small seed dataset and the expanded dataset.

-- ============================================================
-- LEVEL 1: Filtering and sorting
-- ============================================================
-- Q1. Products priced above 1000
SELECT * FROM products WHERE price > 1000;

-- Q2. Three most expensive products
SELECT product_name, price FROM products
ORDER BY price DESC, product_id LIMIT 3;

-- Q3. Customers without a phone number
SELECT * FROM customers WHERE phone IS NULL;

-- Q4. Products priced between 500 and 5000 (inclusive)
SELECT product_name, price FROM products WHERE price BETWEEN 500 AND 5000;

-- Q5. Orders placed in November 2026 (half-open timestamp range)
SELECT * FROM orders
WHERE order_date >= '2026-11-01' AND order_date < '2026-12-01';

-- Q6. Failed and pending payments
SELECT * FROM payments WHERE status IN ('pending', 'failed');

-- ============================================================
-- LEVEL 2: Aggregation
-- ============================================================
-- Q7. Total number of customers
SELECT COUNT(*) AS customer_count FROM customers;

-- Q8. Average, minimum and maximum product prices
SELECT ROUND(AVG(price), 2) AS average_price,
       MIN(price) AS minimum_price, MAX(price) AS maximum_price
FROM products;

-- Q9. Successful payment amount (money received, not placed order value)
SELECT SUM(amount) AS total_revenue FROM payments WHERE status = 'success';

-- Q10. Product count per category ID
SELECT category_id, COUNT(*) AS product_count FROM products
GROUP BY category_id ORDER BY category_id;

-- Q11. Total value of each order
SELECT order_id, SUM(quantity * unit_price) AS total_value
FROM order_items GROUP BY order_id ORDER BY order_id;

-- Q12. Customers with more than one order
SELECT customer_id, COUNT(*) AS order_count FROM orders
GROUP BY customer_id HAVING COUNT(*) > 1 ORDER BY customer_id;

-- ============================================================
-- LEVEL 3: JOINs, subqueries and conditional aggregation
-- ============================================================
-- Q13. Products with category names
SELECT p.product_name, c.category_name, p.price
FROM products p JOIN categories c ON p.category_id = c.category_id;

-- Q14. Orders with customer names
SELECT o.order_id, c.customer_name, o.order_date
FROM orders o JOIN customers c ON o.customer_id = c.customer_id;

-- Q15. Customers who have never ordered
SELECT c.customer_id, c.customer_name FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- Q16. Detailed order information (four tables)
SELECT o.order_id, c.customer_name, p.product_name, oi.quantity, oi.unit_price
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id;

-- Q17. Number of orders per customer, including zero orders
SELECT c.customer_id, c.customer_name, COUNT(o.order_id) AS total_orders
FROM customers c LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name;

-- Q18. Placed order value per customer (includes unpaid orders)
SELECT c.customer_id, c.customer_name,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_order_value
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.customer_name
ORDER BY total_order_value DESC;

-- Q19. Products priced above average
SELECT product_name, price FROM products
WHERE price > (SELECT AVG(price) FROM products);

-- Q20. Customers with successful payments
SELECT customer_id, customer_name FROM customers
WHERE customer_id IN (
    SELECT o.customer_id FROM orders o
    JOIN payments p ON o.order_id = p.order_id WHERE p.status = 'success'
);

-- Q21. Products never ordered
SELECT p.product_id, p.product_name FROM products p
WHERE NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id);

-- Q22. Payment status analysis by method
SELECT payment_method, COUNT(*) AS total_attempts,
       SUM(CASE WHEN status = 'success' THEN 1 ELSE 0 END) AS successful_payments,
       SUM(CASE WHEN status = 'failed' THEN 1 ELSE 0 END) AS failed_payments,
       SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_payments
FROM payments GROUP BY payment_method;

-- ============================================================
-- LEVEL 4: CTEs and window functions
-- ============================================================
-- Q23. Orders worth more than 5000
WITH order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS total_value
    FROM order_items GROUP BY order_id
)
SELECT * FROM order_totals WHERE total_value > 5000;

-- Q24. Customers above average total order value (includes zero-order customers)
WITH customer_totals AS (
    SELECT c.customer_id, c.customer_name,
           COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_value
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT * FROM customer_totals
WHERE total_value > (SELECT AVG(total_value) FROM customer_totals);

-- Q25. Overall product price ranks
SELECT product_name, price, RANK() OVER (ORDER BY price DESC) AS price_rank
FROM products;

-- Q26. Product price ranks within each category
SELECT product_name, category_id, price,
       DENSE_RANK() OVER (PARTITION BY category_id ORDER BY price DESC) AS category_rank
FROM products;

-- Q27. Each product compared to category average
SELECT product_name, category_id, price,
       AVG(price) OVER (PARTITION BY category_id) AS category_avg
FROM products;

-- Q28. Running total of successful payments
SELECT payment_id, payment_time, amount,
       SUM(amount) OVER (ORDER BY payment_time, payment_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue
FROM payments WHERE status = 'success' ORDER BY payment_time, payment_id;

-- Q29. Month-over-month revenue growth
-- Assumes months with successful payments are consecutive; otherwise LAG
-- compares with the previous available month rather than the previous calendar month.
WITH monthly_revenue AS (
    SELECT DATE_TRUNC('month', payment_time) AS month, SUM(amount) AS revenue
    FROM payments WHERE status = 'success'
    GROUP BY DATE_TRUNC('month', payment_time)
), previous_revenue AS (
    SELECT month, revenue, LAG(revenue) OVER (ORDER BY month) AS prev_revenue
    FROM monthly_revenue
)
SELECT month, revenue, prev_revenue,
       ROUND((revenue - prev_revenue) * 100.0 / NULLIF(prev_revenue, 0), 2) AS growth_percentage
FROM previous_revenue ORDER BY month;

-- ============================================================
-- LEVEL 5: Optional advanced revision (reference solutions)
-- ============================================================
-- Q30. Second distinct highest price in each category (includes ties)
WITH ranked_products AS (
    SELECT product_name, category_id, price,
           DENSE_RANK() OVER (PARTITION BY category_id ORDER BY price DESC) AS price_rank
    FROM products
)
SELECT product_name, category_id, price FROM ranked_products WHERE price_rank = 2;

-- Q31. Highest-selling product by ordered quantity
SELECT p.product_id, p.product_name, SUM(oi.quantity) AS total_quantity
FROM products p JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_quantity DESC, p.product_id LIMIT 1;

-- Q32. Orders whose successful payments do not equal order value
-- Aggregate separately before joining to avoid multiplying payment and item rows.
WITH order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS total_value
    FROM order_items GROUP BY order_id
), payment_totals AS (
    SELECT order_id, SUM(amount) AS paid_amount
    FROM payments WHERE status = 'success' GROUP BY order_id
)
SELECT o.order_id, COALESCE(ot.total_value, 0) AS total_value,
       COALESCE(pt.paid_amount, 0) AS paid_amount,
       COALESCE(ot.total_value, 0) - COALESCE(pt.paid_amount, 0) AS difference
FROM orders o
LEFT JOIN order_totals ot ON o.order_id = ot.order_id
LEFT JOIN payment_totals pt ON o.order_id = pt.order_id
WHERE COALESCE(ot.total_value, 0) <> COALESCE(pt.paid_amount, 0);

-- Q33. Top three products by placed order value (guided assessment solution)
SELECT p.product_name, SUM(oi.quantity) AS total_quantity,
       SUM(oi.quantity * oi.unit_price) AS total_order_value
FROM order_items oi JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_order_value DESC, p.product_id LIMIT 3;

-- Q34. Top three customers by placed order value (guided assessment solution)
SELECT c.customer_name, SUM(oi.quantity * oi.unit_price) AS total_order_value
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.customer_name
ORDER BY total_order_value DESC, c.customer_id LIMIT 3;
