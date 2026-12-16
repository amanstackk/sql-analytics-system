-- P02 | Indexing and EXPLAIN experiments.
-- Run sections individually, in order, to reproduce the guided experiments.
-- This script drops/recreates ONLY the two project-created orders indexes.
-- It never deletes table data. Do not run on a production database.

-- 1. Baseline: no custom orders indexes
DROP INDEX IF EXISTS idx_orders_customer_id;
DROP INDEX IF EXISTS idx_orders_customer_date;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id = 500;

-- 2. Single-column B-tree index
CREATE INDEX idx_orders_customer_id ON orders(customer_id);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id = 500;

-- 3. Selectivity: most rows match, so a sequential scan may be cheaper.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id > 100;

-- 4. Customer + date with only the single-column index
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id = 500
AND order_date >= '2026-06-01' AND order_date < '2026-07-01';

-- 5. Composite B-tree index; repeat exactly the same query
CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id = 500
AND order_date >= '2026-06-01' AND order_date < '2026-07-01';

-- 6. Column ordering: isolate the composite index.
-- The composite index is retained as the final custom orders index.
DROP INDEX idx_orders_customer_id;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE customer_id = 500;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE order_date >= '2026-06-01' AND order_date < '2026-06-02';

-- Verify final index configuration.
SELECT indexname, indexdef FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'orders' ORDER BY indexname;

-- OPTIONAL INDEPENDENT CHALLENGE (not verified in the original project):
-- EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM payments WHERE order_id = 500;
-- Choose an appropriate index, rerun, and compare execution plans.
-- For reliable measurements, repeat each read query under comparable cache
-- conditions and report a median; keep planning and execution times separate.
