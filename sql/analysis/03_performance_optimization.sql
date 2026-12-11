-- =====================================================
-- OLIST E-COMMERCE PROJECT
-- QUERY PERFORMANCE ANALYSIS
-- Seller-level approval timestamp anomalies
-- =====================================================


-- =====================================================
-- 1. BASELINE EXECUTION PLAN
-- =====================================================

-- Historical baseline:
-- This execution plan was originally evaluated before
-- creating the approval timestamp index and increasing
-- the column-specific statistics target.
--
-- Original query execution time: 9.549 ms
-- CTE version execution time: 9.651 ms
--
-- Estimated total cost: 3382.74
-- Shared buffer hits: 4370
--
-- Re-executing this section after index creation and
-- statistics adjustments will not reproduce the
-- original baseline execution plan.

RESET enable_hashjoin;

EXPLAIN (ANALYZE, BUFFERS)

WITH seller_metrics AS (

    SELECT oi.seller_id,

        COUNT(DISTINCT o.order_id) AS total_orders,

        COUNT(DISTINCT
            CASE
                WHEN o.order_approved_at >
                     o.order_delivered_carrier_date
                THEN o.order_id
            END
        ) AS total_anomalous_orders

    FROM raw.orders AS o
    INNER JOIN raw.order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_approved_at >= '2018-07-05 16:00:00'
        AND o.order_approved_at < '2018-07-05 17:00:00'
        AND o.order_delivered_carrier_date IS NOT NULL

    GROUP BY oi.seller_id
)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;

-- =====================================================
-- 2. INDEX OPTIMIZATION
-- =====================================================

-- 2.1 Inspect existing indexes

SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'raw'
    AND tablename IN ('orders', 'order_items');


-- 2.2 Create approval timestamp index

CREATE INDEX IF NOT EXISTS idx_orders_approved_at
ON raw.orders (order_approved_at);


-- Historical observations after index creation:
-- Sequential Scan replaced by Bitmap Index Scan
-- and Bitmap Heap Scan on raw.orders.
--
-- Execution time before indexing: 9.651 ms
-- Execution time after indexing: 4.615 ms
--
-- Estimated total cost before indexing: 3382.74
-- Estimated total cost after indexing: 82.30
--
-- Estimated orders within approval window: 7
-- Actual orders within approval window: 634
--
-- Indexing improved data access efficiency but
-- did not resolve the cardinality estimation error.

-- 2.3 Inspect statistics configuration

SHOW default_statistics_target;

SELECT
    attname AS column_name,
    attstattarget AS statistics_target
FROM pg_attribute
WHERE attrelid = 'raw.orders'::regclass
    AND attname = 'order_approved_at';

-- A value of -1 indicates that the column inherits
-- the default statistics target.
--
-- Original effective statistics target: 100


-- 2.4 Refresh existing table statistics

ANALYZE raw.orders;


-- Historical observations after ANALYZE:
-- Estimated orders: 7
-- Actual orders: 634
-- Execution time: 4.490 ms
-- Estimated total cost: 90.83
-- Join strategy: Nested Loop
--
-- Refreshing existing statistics did not resolve
-- the cardinality estimation error.

-- 2.5 Increase column-specific statistics target

ALTER TABLE raw.orders
ALTER COLUMN order_approved_at
SET STATISTICS 1000;

ANALYZE raw.orders;

-- Verify the updated statistics target

SELECT
    attname AS column_name,
    attstattarget AS statistics_target
FROM pg_attribute
WHERE attrelid = 'raw.orders'::regclass
    AND attname = 'order_approved_at';


-- Historical observations:
-- Previous effective statistics target: 100
-- Experimental statistics target: 1000
--
-- Estimated orders before adjustment: 7
-- Estimated orders after adjustment: 566
-- Actual orders: 634
--
-- Absolute percentage estimation error:
-- Before adjustment: 98.90%
-- After adjustment: 10.73%
--
-- Increasing statistical resolution substantially
-- improved cardinality estimation.
--
-- However, PostgreSQL changed its selected join
-- strategy from Nested Loop to Hash Join.
--
-- Initial Hash Join execution time: 54.052 ms
-- Shared buffer hits: 1090
-- Shared buffer reads: 1767
--
-- Additional executions were required to evaluate
-- the influence of cache conditions.
--
-- Improved cardinality estimation does not necessarily
-- guarantee improved query execution performance.
--
-- The statistics target of 1000 is experimental
-- and remains subject to further evaluation.

-- =====================================================
-- 3. INDEXED EXECUTION PLAN WITH UPDATED STATISTICS
-- =====================================================

EXPLAIN (ANALYZE, BUFFERS)

WITH seller_metrics AS (

    SELECT oi.seller_id,

        COUNT(DISTINCT o.order_id) AS total_orders,

        COUNT(DISTINCT
            CASE
                WHEN o.order_approved_at >
                     o.order_delivered_carrier_date
                THEN o.order_id
            END
        ) AS total_anomalous_orders

    FROM raw.orders AS o
    INNER JOIN raw.order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_approved_at >= '2018-07-05 16:00:00'
        AND o.order_approved_at < '2018-07-05 17:00:00'
        AND o.order_delivered_carrier_date IS NOT NULL

    GROUP BY oi.seller_id
)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;

-- Observed execution plan:
-- Bitmap Index Scan using idx_orders_approved_at
-- Bitmap Heap Scan on orders
-- Sequential Scan on order_items
-- Hash Join
-- GroupAggregate
-- Sort
--
-- Statistics target: 1000
--
-- Recorded execution times with cached data:
-- Run 1: 12.373 ms
-- Run 2: 12.503 ms
-- Run 3: 12.291 ms
--
-- Mean execution time: 12.389 ms
-- Median execution time: 12.373 ms
--
-- Shared buffer hits: 2857
-- Shared buffer reads: 0
--
-- Estimated orders identified by index: 566
-- Actual orders identified by index: 634
-- Orders excluded due to NULL carrier timestamp: 2
-- Eligible orders: 632
--
-- Estimated joined rows: 630
-- Actual joined rows: 726
-- Seller-level output records: 353
--
-- Repeated executions reduced the influence
-- of differences in cache conditions.

-- =====================================================
-- 4. ALTERNATIVE JOIN STRATEGY
-- =====================================================

-- Temporarily discourage Hash Join to evaluate
-- an alternative execution strategy.

SET enable_hashjoin = off;

EXPLAIN (ANALYZE, BUFFERS)

WITH seller_metrics AS (

    SELECT oi.seller_id,

        COUNT(DISTINCT o.order_id) AS total_orders,

        COUNT(DISTINCT
            CASE
                WHEN o.order_approved_at >
                     o.order_delivered_carrier_date
                THEN o.order_id
            END
        ) AS total_anomalous_orders

    FROM raw.orders AS o
    INNER JOIN raw.order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_approved_at >= '2018-07-05 16:00:00'
        AND o.order_approved_at < '2018-07-05 17:00:00'
        AND o.order_delivered_carrier_date IS NOT NULL

    GROUP BY oi.seller_id
)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;


-- Observed execution plan:
-- Bitmap Index Scan using idx_orders_approved_at
-- Bitmap Heap Scan on orders
-- Index Scan using order_items_pkey
-- Nested Loop
-- GroupAggregate
-- Sort
--
-- Index searches on order_items: 632
-- Joined rows: 726
-- Seller-level output records: 353
--
-- Recorded execution times:
-- Run 1: 7.924 ms
-- Run 2: 4.606 ms
-- Run 3: 4.544 ms
--
-- Median execution time: 4.606 ms
-- Shared buffer hits in final run: 3067

RESET enable_hashjoin;

-- =====================================================
-- 5. RESULT EQUIVALENCE VALIDATION
-- =====================================================

-- 5.1 Store results with default join configuration

RESET enable_hashjoin;

CREATE TEMP TABLE hash_join_results AS

WITH seller_metrics AS (

    SELECT oi.seller_id,

        COUNT(DISTINCT o.order_id) AS total_orders,

        COUNT(DISTINCT
            CASE
                WHEN o.order_approved_at >
                     o.order_delivered_carrier_date
                THEN o.order_id
            END
        ) AS total_anomalous_orders

    FROM raw.orders AS o
    INNER JOIN raw.order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_approved_at >= '2018-07-05 16:00:00'
        AND o.order_approved_at < '2018-07-05 17:00:00'
        AND o.order_delivered_carrier_date IS NOT NULL

    GROUP BY oi.seller_id
)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;

-- Result: 353 records

-- 5.2 Store results with alternative join configuration

SET enable_hashjoin = off;

CREATE TEMP TABLE nested_loop_results AS

WITH seller_metrics AS (

    SELECT oi.seller_id,

        COUNT(DISTINCT o.order_id) AS total_orders,

        COUNT(DISTINCT
            CASE
                WHEN o.order_approved_at >
                     o.order_delivered_carrier_date
                THEN o.order_id
            END
        ) AS total_anomalous_orders

    FROM raw.orders AS o
    INNER JOIN raw.order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_approved_at >= '2018-07-05 16:00:00'
        AND o.order_approved_at < '2018-07-05 17:00:00'
        AND o.order_delivered_carrier_date IS NOT NULL

    GROUP BY oi.seller_id
)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;

-- Result: 353 records

-- 5.3 Bidirectional result comparison

SELECT *
FROM hash_join_results

EXCEPT ALL

SELECT *
FROM nested_loop_results;

-- Result: 0 rows

SELECT *
FROM nested_loop_results

EXCEPT ALL

SELECT *
FROM hash_join_results;

-- Result: 0 rows
--
-- Conclusion:
-- Both stored result sets contain identical records,
-- including duplicate multiplicities.
-- Result equivalence confirmed.

-- =====================================================
-- 6. RESTORE PLANNER CONFIGURATION
-- =====================================================

RESET enable_hashjoin;

SHOW enable_hashjoin;

-- Expected result: on

-- =====================================================
-- 7. CLEANUP
-- =====================================================

DROP TABLE IF EXISTS pg_temp.hash_join_results;
DROP TABLE IF EXISTS pg_temp.nested_loop_results;

-- =====================================================
-- 8. PERFORMANCE CONCLUSION
-- =====================================================

-- INDEX OPTIMIZATION
--
-- The approval timestamp index reduced unnecessary
-- examination of records in raw.orders.
--
-- Execution time before indexing: 9.651 ms
-- Execution time after indexing: 4.615 ms
--
-- Observed execution time reduction: 52.18%
--
-- These measurements represent individual executions
-- rather than repeated benchmark results.

-- CARDINALITY ESTIMATION
--
-- Refreshing existing statistics did not resolve
-- the original cardinality estimation error.
--
-- Increasing the statistics target from 100 to 1000
-- improved the estimated number of orders within
-- the investigated approval window.
--
-- Original estimated rows: 7
-- Updated estimated rows: 566
-- Actual rows: 634
--
-- Absolute percentage estimation error:
-- Before adjustment: 98.90%
-- After adjustment: 10.73%
--
-- Improved cardinality estimation influenced the
-- optimizer to select a different join strategy.

-- JOIN STRATEGY COMPARISON
--
-- The default indexed execution plan used a Hash Join
-- and performed a sequential scan of 112,650 order items.
--
-- The alternative execution plan used a Nested Loop
-- and performed 632 index searches using the existing
-- composite primary key of order_items.
--
-- Both strategies were evaluated with:
-- Identical analytical query
-- Identical dataset
-- Identical approval timestamp index
-- Identical statistics target of 1000
-- Comparable shared buffer cache conditions
--
-- Hash Join execution times:
-- Run 1: 12.373 ms
-- Run 2: 12.503 ms
-- Run 3: 12.291 ms
--
-- Mean execution time: 12.389 ms
-- Median execution time: 12.373 ms
--
-- Nested Loop execution times:
-- Run 1: 7.924 ms
-- Run 2: 4.606 ms
-- Run 3: 4.544 ms
--
-- Mean execution time: 5.691 ms
-- Median execution time: 4.606 ms
--
-- Median-based execution time reduction: 62.77%
-- Median-based speedup: 2.69x
--
-- The median was selected as the primary comparative
-- statistic to reduce the influence of variability
-- in individual executions.

-- RESULT EQUIVALENCE
--
-- Both temporary result tables contained 353 records.
--
-- Bidirectional EXCEPT ALL comparisons returned
-- zero differences, confirming equivalence between
-- the stored result sets.
--
-- Result equivalence was established independently
-- of output ordering.

-- FINAL DECISIONS AND LIMITATIONS
--
-- The CTE was retained for readability and maintainability.
--
-- The approval timestamp index was retained to support
-- efficient timestamp range filtering.
--
-- The alternative join strategy demonstrated better
-- execution performance under the tested conditions.
--
-- Improved cardinality estimation does not necessarily
-- guarantee improved execution performance.
--
-- These findings are specific to the dataset,
-- filtering conditions, hardware and cache state.
--
-- Disabling Hash Join globally is not recommended
-- based on this isolated experiment.
--
-- The session-level Hash Join configuration was restored.
--
-- The column-specific statistics target of 1000
-- was not reverted and remains experimental.