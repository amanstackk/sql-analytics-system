-- P02 | Small sample dataset: 42 records across six tables.
-- Run ONCE after schema.sql in a fresh database with identity counters starting at 1.
-- Do not run on the already populated project database.
BEGIN;

INSERT INTO customers (customer_name, email, phone) VALUES
('Rahul Sharma', 'rahul@example.com', '9876543210'),
('Priya Verma', 'priya@example.com', '9876543211'),
('Aman Gupta', 'aman@example.com', '9876543212'),
('Sneha Jain', 'sneha@example.com', '9876543213'),
('Riya Singh', 'riya@example.com', NULL);

INSERT INTO categories (category_name) VALUES
('Electronics'), ('Clothing'), ('Accessories');

INSERT INTO products (product_name, category_id, price) VALUES
('Laptop', 1, 55000.00),
('Smartphone', 1, 25000.00),
('T-Shirt', 2, 800.00),
('Jeans', 2, 1500.00),
('Mouse', 3, 500.00),
('Keyboard', 3, 1200.00),
('Headphones', 3, 2000.00);

INSERT INTO orders (customer_id, order_date) VALUES
(1, '2026-10-05 10:30:00'),
(2, '2026-10-12 12:15:00'),
(1, '2026-11-03 15:20:00'),
(3, '2026-11-15 11:45:00'),
(4, '2026-12-01 17:30:00'),
(2, '2026-12-05 09:15:00'),
(3, '2026-12-08 14:10:00');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 50000.00), (1, 5, 2, 500.00),
(2, 3, 1, 800.00), (2, 4, 1, 1500.00),
(3, 6, 1, 1200.00), (3, 5, 1, 500.00),
(4, 2, 1, 25000.00), (4, 5, 1, 500.00),
(5, 3, 2, 750.00), (5, 4, 1, 1500.00),
(6, 6, 1, 1200.00), (7, 2, 1, 24000.00);

INSERT INTO payments (order_id, payment_time, amount, payment_method, status) VALUES
(1, '2026-10-05 10:32:00', 51000, 'upi', 'failed'),
(1, '2026-10-05 10:35:00', 51000, 'credit_card', 'success'),
(2, '2026-10-12 12:17:00', 2300, 'upi', 'success'),
(3, '2026-11-03 15:22:00', 1700, 'debit_card', 'success'),
(4, '2026-11-15 11:47:00', 25500, 'credit_card', 'success'),
(5, '2026-12-01 17:32:00', 3000, 'upi', 'success'),
(6, '2026-12-05 09:17:00', 1200, 'upi', 'pending'),
(7, '2026-12-08 14:12:00', 24000, 'debit_card', 'failed');

COMMIT;
