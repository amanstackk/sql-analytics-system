-- P02 | Large synthetic dataset for performance experiments.
-- Run ONCE after seed.sql, assuming seed IDs start at 1 and end at 7 for orders.
-- Do NOT rerun against your existing populated database.
-- Random data varies between runs, so query timings and matches may differ.
BEGIN;

-- 1. 10,000 additional customers
INSERT INTO customers (customer_name, email, phone)
SELECT 'Customer ' || n,
       'customer' || n || '@example.com',
       CAST(9000000000 + n AS VARCHAR)
FROM generate_series(1, 10000) AS g(n);

-- 2. 1,000 additional products
INSERT INTO products (product_name, category_id, price)
SELECT 'Product ' || n,
       FLOOR(random() * 3 + 1)::INTEGER,
       ROUND((100 + random() * 49900)::NUMERIC, 2)
FROM generate_series(1, 1000) AS g(n);

-- 3. 100,000 additional orders with valid customer references
INSERT INTO orders (customer_id, order_date)
SELECT c.ids[FLOOR(random() * cardinality(c.ids))::INTEGER + 1],
       TIMESTAMP '2026-01-01' + random() * INTERVAL '330 days'
FROM generate_series(1, 100000) AS g(n)
CROSS JOIN (SELECT ARRAY_AGG(customer_id) AS ids FROM customers) c;

-- 4. Three distinct products per new order (300,000 additional items)
WITH product_catalog AS (
    SELECT ARRAY_AGG(product_id ORDER BY product_id) AS ids FROM products
)
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, FLOOR(random() * 5 + 1)::INTEGER, p.price
FROM orders o
CROSS JOIN generate_series(1, 3) AS g(n)
CROSS JOIN product_catalog pc
JOIN products p ON p.product_id = pc.ids[
    ((o.order_id::BIGINT * 17 + g.n * 31) % cardinality(pc.ids) + 1)::INTEGER
]
WHERE o.order_id > 7;

-- 5. One payment attempt per new order; about 85% succeed.
INSERT INTO payments (order_id, payment_time, amount, payment_method, status)
SELECT o.order_id,
       o.order_date + INTERVAL '5 minutes',
       SUM(oi.quantity * oi.unit_price),
       (ARRAY['upi', 'debit_card', 'credit_card', 'cash'])
           [FLOOR(random() * 4 + 1)::INTEGER],
       CASE WHEN random() < 0.85 THEN 'success'
            WHEN random() < 0.5 THEN 'pending'
            ELSE 'failed' END
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_id > 7
GROUP BY o.order_id, o.order_date;

COMMIT;

-- Refresh planner statistics.
ANALYZE;

-- Verify counts (expected: 10,005; 3; 1,007; 100,007; 300,012; 100,008).
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'categories', COUNT(*) FROM categories
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments', COUNT(*) FROM payments;
