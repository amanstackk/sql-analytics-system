# P02 — SQL Analytics System

A PostgreSQL learning project that models e-commerce data, explores business analytics with SQL, and investigates query execution plans and indexing using a synthetic dataset. This is a database-only project, not a full e-commerce application.

## Database design

Six related tables enforce primary keys, foreign keys, uniqueness, required values and domain constraints.

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    CATEGORIES ||--o{ PRODUCTS : classifies
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : appears_in
    ORDERS ||--o{ PAYMENTS : has_attempts
```

- `customers`: customer identity and contact information.
- `categories`: consistent category names.
- `products`: product catalog and current prices.
- `orders`: customer references and order timestamps.
- `order_items`: junction table with composite primary key `(order_id, product_id)`, quantity and historical purchase price (`unit_price`).
- `payments`: payment attempts, methods, amounts and statuses.

The design deliberately excludes inventory, shipping, refunds and other full-platform features. Order value uses the purchase price, not the current product price. Successful payments represent money received; placed order value includes unpaid orders.

## Repository structure

| File | Purpose |
| --- | --- |
| `schema.sql` | Table definitions and constraints |
| `seed.sql` | Small sample dataset for SQL practice |
| `generate_data.sql` | Bulk synthetic data for performance experiments |
| `queries.sql` | 34 reference queries, from filtering to advanced analytics |
| `indexes.sql` | Reproducible indexing and execution-plan experiments |
| `README.md` | Design, setup and measured results |

## Setup and usage

Requires PostgreSQL and a SQL client such as pgAdmin. No application server or Python dependencies are required.

1. Create a **new empty** database named `ecommerce_analytics` (or use a separate test database if this name already exists).
2. Run `schema.sql` once.
3. Run `seed.sql` once. Its foreign keys assume fresh identity sequences starting at 1.
4. Run selected statements from `queries.sql` against the small dataset.
5. Run `generate_data.sql` once to expand the dataset and refresh planner statistics.
6. Run the sections of `indexes.sql` in sequence to compare the execution plans.

If the database is already populated, do not rerun the schema, seed or generation scripts. The files are a source-controlled record for rebuilding from scratch. Run the analytics and indexing statements selectively. The indexing script resets the two named experimental orders indexes before rebuilding them.

## Dataset

| Table | Seed rows | Expected expanded rows |
| --- | ---: | ---: |
| Customers | 5 | 10,005 |
| Categories | 3 | 3 |
| Products | 7 | 1,007 |
| Orders | 7 | 100,007 |
| Order items | 12 | 300,012 |
| Payments | 8 | 100,008 |
| **Total** | **42** | **511,042** |

The expanded dataset is synthetic, with randomized customers, dates, prices and payment statuses. Product assignments to orders use a deterministic pattern. It is intended for learning, not as a realistic production traffic model. Random data and performance vary between builds.

## SQL analytics

The reference queries cover filters, aggregations, joins, subqueries, conditional aggregation, CTEs and window functions. Examples include customer order totals, payment success counts, product price rankings, running payment revenue, month-over-month revenue growth and payment reconciliation.

## Indexing experiments

The following results were recorded from the guided experiments on the local PostgreSQL database. Execution time excludes the separately reported planning time. Buffer accesses count shared hits plus reads at the execution node, without double-counting its children.

| Query / index configuration | Execution strategy | Execution time (ms) | Planning time (ms) | Buffer accesses | Matching rows |
| --- | --- | ---: | ---: | ---: | ---: |
| Customer 500, no custom index | Sequential Scan | 4.446 | 0.121 | 541 | 10 |
| Customer 500, single-column index | Bitmap Heap Scan | 0.131 | 2.406 | 11 | 10 |
| Customer ID > 100, single-column index present | Sequential Scan | 9.239 | 0.238 | 541 | 99,038 |
| Customer 500 + June date range, single-column index | Bitmap Heap Scan | 0.293 | 0.396 | 11 | 0 |
| Customer 500 + June date range, composite index | Index Scan | 0.081 | 2.072 | 3 | 0 |
| Customer 500, composite index only | Bitmap Heap Scan | 0.096 | 2.061 | 12 | 10 |
| June 1 date-only filter, both indexes present | Sequential Scan | 9.406 | 0.257 | 541 | 280 |

### Observations

- Customer-only lookup execution time fell from 4.446 ms to 0.131 ms with the single-column index (97.05% reduction in the observed runs).
- The composite index also supported customer-only lookup (0.096 ms, a 97.84% reduction versus the original baseline).
- Customer-and-date lookup execution time fell from 0.293 ms to 0.081 ms with the composite index. The index evaluated both predicates and avoided fetching 10 irrelevant orders. This query returned no records in either run.
- PostgreSQL selected a sequential scan when almost all orders matched, despite an existing index.
- The final custom orders index is `idx_orders_customer_date` on `(customer_id, order_date)`. The separate customer index was removed for the final experiment. A date-only query was observed to use a sequential scan when both experimental indexes existed; the provided script can also test it after dropping the standalone index.

**Limitations:** These are single-run observations, not a controlled repeated benchmark. Cache state and planning overhead differed across runs. Do not interpret the speedups as guaranteed or production-scale results. Repeat with comparable conditions and report median timings for stronger evidence.

## Learning status

- Guided core: relational schema, constraints, seed data, bulk data generation, SQL revision, indexing and execution-plan experiments.
- Reference SQL solutions include assisted work; independent joins and aggregation proficiency still needs revision and verification.
- Pending: independent payment-index experiment, repeated benchmarking and independent analytical assessment.

The objective is practical database foundations for backend development, not a claim of independent SQL mastery or production database experience.
# sql-analytics-system
