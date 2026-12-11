# Query Performance Optimization Report

## 1. Objective

This document describes the query performance investigation conducted during the seller-level analysis of chronological order approval anomalies in the Olist E-commerce Analytics Project.

The objectives were to:

- Evaluate query execution performance.
- Identify inefficient data access operations.
- Investigate the impact of indexing.
- Evaluate PostgreSQL cardinality estimation accuracy.
- Compare alternative join strategies.
- Validate that performance optimization did not alter analytical results.
- Document optimization decisions, trade-offs, and limitations.

## 2. Technical Environment

| Component | Description |
|---|---|
| Database management system | PostgreSQL 18 |
| Database administration tool | pgAdmin 4 |
| Code editor | Visual Studio Code |
| Query language | SQL |
| Execution plan analysis | `EXPLAIN (ANALYZE, BUFFERS)` |
| Dataset | Olist Brazilian E-commerce Public Dataset |

### 2.1. Tables Involved

| Table | Records | Primary key |
|---|---:|---|
| `raw.orders` | 99,441 | `order_id` |
| `raw.order_items` | 112,650 | `order_id`, `order_item_id` |

The tables have a logical one-to-many relationship through `order_id`.

## 3. Analytical Query

The query was developed to investigate the distribution of chronological approval anomalies among sellers during a specific approval window.

**Investigated period:**

July 5, 2018, from 16:00 inclusive to 17:00 exclusive.

**Anomaly condition:**

```sql
order_approved_at > order_delivered_carrier_date
```

Orders with missing carrier handover timestamps were excluded because their chronological sequence could not be evaluated.

The analytical query incorporated:

- Multi-table joins.
- Conditional aggregation.
- Distinct order counting.
- Timestamp range filtering.
- Seller-level grouping.
- Percentage calculations.
- A Common Table Expression (CTE).

The final output contained four columns:

| Column | Description |
|---|---|
| `seller_id` | Unique seller identifier |
| `total_orders` | Total eligible orders associated with the seller |
| `total_anomalous_orders` | Total anomalous orders associated with the seller |
| `anomaly_rate_seller` | Percentage of eligible orders presenting chronological anomalies |

## 4. Query Refactoring

### 4.1. Original Query

The original query performed conditional aggregation and percentage calculations within a single `SELECT` statement.

Although functionally correct, the query contained repeated aggregation expressions, reducing readability and maintainability.

### 4.2. Common Table Expression

The query was refactored using a CTE named `seller_metrics`.

The aggregation stage was separated from the subsequent anomaly rate calculation.

This approach improved:

- Code readability.
- Maintainability.
- Separation of analytical logic.
- Reusability of calculated metrics.
- Ease of validation.

### 4.3. Performance Evaluation

Both versions were evaluated using:

```sql
EXPLAIN (ANALYZE, BUFFERS)
```

| Metric | Original query | CTE version |
|---|---:|---:|
| Execution time | 9.549 ms | 9.651 ms |
| Planning time | 0.223 ms | 0.311 ms |
| Estimated total cost | 3382.74 | 3382.74 |
| Shared buffer hits | 4,370 | 4,370 |
| Joined records | 726 | 726 |
| Output records | 353 | 353 |

PostgreSQL inlined the CTE rather than materializing it as a separate intermediate result.

The underlying data access, join, and aggregation operations remained essentially unchanged.

The observed execution time difference of 0.102 ms was insufficient to establish a meaningful performance difference.

**Conclusion:** The CTE was retained primarily for readability and maintainability rather than demonstrated execution speed improvement.

## 5. Baseline Execution Plan Investigation

### 5.1. Data Access Operations

The initial execution plan included:

- Sequential Scan on `raw.orders`.
- Index Scan on `raw.order_items`.
- Nested Loop Join.
- Sort.
- GroupAggregate.
- Final Sort.

The primary key index on `raw.order_items` was already being used to retrieve matching order items.

However, PostgreSQL performed a sequential scan on the orders table to identify records within the investigated approval window.

### 5.2. Filtering Efficiency

| Metric | Records |
|---|---:|
| Orders examined | 99,441 |
| Orders retained | 632 |
| Orders removed by filtering | 98,809 |
| Percentage of records discarded | 99.36% |

The query required less than 1% of the orders table.

This identified a potential optimization opportunity through targeted indexing of the approval timestamp column.

### 5.3. Join Cardinality

| Processing stage | Records |
|---|---:|
| Eligible orders | 632 |
| Joined order-item records | 726 |
| Additional records after joining | 94 |
| Final seller-level records | 353 |

The increase in records after joining confirmed the importance of accounting for the one-to-many relationship between orders and order items.

`COUNT(DISTINCT order_id)` was used to prevent multiple items associated with the same order from inflating seller-level order counts.

## 6. Index Optimization

### 6.1. Existing Index Investigation

Existing indexes were inspected using the PostgreSQL system view `pg_indexes`.

The investigation identified primary key indexes on both tables but no dedicated index on `order_approved_at`.

### 6.2. Index Selection

The `order_approved_at` column was selected for indexing because it was used in a highly selective timestamp range filter.

A B-tree index was considered appropriate because it supports range comparisons, including the `>=` and `<` operators used in the analytical query.

The following index was created:

```sql
CREATE INDEX IF NOT EXISTS idx_orders_approved_at
ON raw.orders (order_approved_at);
```

### 6.3. Execution Plan Changes

After index creation, PostgreSQL replaced the sequential scan on `raw.orders` with:

- Bitmap Index Scan.
- Bitmap Heap Scan.

The Bitmap Index Scan identified records within the approval window.

The Bitmap Heap Scan retrieved the corresponding table records and applied the remaining eligibility condition.

| Processing stage | Records |
|---|---:|
| Orders identified through the index | 634 |
| Orders excluded due to missing carrier timestamps | 2 |
| Eligible orders | 632 |

### 6.4. Performance Comparison

| Metric | Before indexing | After indexing |
|---|---:|---:|
| Execution time | 9.651 ms | 4.615 ms |
| Estimated total cost | 3382.74 | 82.30 |
| Shared buffer hits | 4,370 | 3,064 |
| Shared buffer reads | 0 | 3 |
| Orders removed by filtering | 98,809 | 2 |
| Joined records | 726 | 726 |
| Output records | 353 | 353 |

The observed execution time decreased by approximately 52.18%.

The estimated execution cost decreased by approximately 97.57%.

These measurements represent individual executions and should not be interpreted as statistically established performance improvements.

Nevertheless, the execution plan confirmed that the index reduced unnecessary examination of order records.

## 7. Cardinality Estimation Investigation

### 7.1. Identification of Estimation Errors

Despite the improvement in data access efficiency, PostgreSQL continued to significantly underestimate the number of orders within the investigated approval window.

| Metric | Records |
|---|---:|
| Estimated orders within the approval window | 7 |
| Actual orders within the approval window | 634 |
| Underestimation factor | 90.57 |

Accurate cardinality estimates are important because PostgreSQL uses them when evaluating alternative execution strategies.

The unusual concentration of approval timestamps identified during the data quality investigation suggested that the existing statistical representation might not adequately capture the distribution of values.

### 7.2. Refreshing Table Statistics

Table statistics were refreshed using:

```sql
ANALYZE raw.orders;
```

The analytical query was subsequently executed again using `EXPLAIN (ANALYZE, BUFFERS)`.

| Metric | Before `ANALYZE` | After `ANALYZE` |
|---|---:|---:|
| Estimated orders within the approval window | 7 | 7 |
| Actual orders within the approval window | 634 | 634 |
| Estimated total cost | 82.30 | 90.83 |
| Execution time | 4.615 ms | 4.490 ms |
| Join strategy | Nested Loop | Nested Loop |

Refreshing the table statistics did not meaningfully improve cardinality estimation.

The small difference in execution time was insufficient to establish an additional performance improvement.

### 7.3. Increasing Statistical Resolution

The existing statistics configuration was investigated using:

```sql
SHOW default_statistics_target;
```

The column-specific configuration was inspected through the PostgreSQL system catalog `pg_attribute`.

The effective statistics target for `order_approved_at` was 100.

A targeted experiment was conducted by increasing the statistics target specifically for the approval timestamp column:

```sql
ALTER TABLE raw.orders
ALTER COLUMN order_approved_at
SET STATISTICS 1000;

ANALYZE raw.orders;
```

The adjustment was restricted to the investigated column to avoid unnecessary statistics collection and planning overhead for unrelated columns.

The value of 1000 was selected as an experimental configuration rather than an established optimal setting.

### 7.4. Cardinality Estimation Results

| Metric | Statistics target 100 | Statistics target 1000 |
|---|---:|---:|
| Estimated orders within the approval window | 7 | 566 |
| Actual orders within the approval window | 634 | 634 |
| Absolute percentage estimation error | 98.90% | 10.73% |
| Estimated joined records | 8 | 630 |
| Actual joined records | 726 | 726 |
| Selected join strategy | Nested Loop | Hash Join |

Increasing the statistics target substantially improved cardinality estimation accuracy.

This result supported the hypothesis that insufficient statistical resolution contributed to the original estimation error.

However, the improved estimates also influenced the execution strategy selected by PostgreSQL.

## 8. Join Strategy Investigation

### 8.1. Unexpected Performance Regression

After increasing the statistics target, PostgreSQL selected a Hash Join instead of the previously observed Nested Loop.

The new execution plan included a sequential scan of the `raw.order_items` table.

| Metric | Previous Nested Loop | Initial Hash Join |
|---|---:|---:|
| Execution time | 4.490 ms | 54.052 ms |
| Shared buffer hits | 3,067 | 1,090 |
| Shared buffer reads | 0 | 1,767 |
| Output records | 353 | 353 |

Despite substantially improved cardinality estimates, the observed execution time increased.

However, the difference in shared buffer reads introduced an additional variable that prevented the performance regression from being attributed exclusively to the change in join strategy.

### 8.2. Cache Effect Investigation

The Hash Join query was executed repeatedly without modifying the SQL statement, indexes, or statistics configuration.

The objective was to reduce the influence of differences in cache conditions.

| Metric | Run 1 | Run 2 | Run 3 |
|---|---:|---:|---:|
| Execution time (ms) | 12.373 | 12.503 | 12.291 |
| Planning time (ms) | 0.269 | 0.257 | 0.291 |
| Shared buffer hits | 2,857 | 2,857 | 2,857 |
| Shared buffer reads | 0 | 0 | 0 |
| Output records | 353 | 353 | 353 |

**Mean execution time:** 12.389 ms.

**Median execution time:** 12.373 ms.

The repeated executions demonstrated that the initial Hash Join execution time was substantially influenced by cache conditions.

However, the cached Hash Join executions remained slower than the previously observed Nested Loop execution.

This justified further investigation of the execution strategy itself.

### 8.3. Controlled Join Strategy Experiment

To investigate the impact of the join strategy independently of the statistics target, the statistics target was maintained at 1000.

Hash Join was temporarily discouraged using a session-level PostgreSQL configuration:

```sql
SET enable_hashjoin = off;
```

The following conditions were maintained:

- Identical analytical query.
- Identical dataset.
- Identical approval timestamp index.
- Identical statistics target.
- Comparable shared buffer cache conditions.

PostgreSQL subsequently selected a Nested Loop with indexed access to `raw.order_items`.

The configuration adjustment was used exclusively for diagnostic purposes.

### 8.4. Nested Loop Benchmark

The alternative execution plan was evaluated through three repeated executions.

| Metric | Run 1 | Run 2 | Run 3 |
|---|---:|---:|---:|
| Execution time (ms) | 7.924 | 4.606 | 4.544 |
| Planning time (ms) | 1.053 | 0.367 | 0.285 |
| Shared buffer hits | 3,073 | 3,067 | 3,067 |
| Shared buffer reads | 0 | 0 | 0 |
| Index searches | 632 | 632 | 632 |
| Joined records | 726 | 726 | 726 |
| Output records | 353 | 353 | 353 |

**Mean execution time:** 5.691 ms.

**Median execution time:** 4.606 ms.

The Nested Loop performed faster than the Hash Join in all three recorded executions.

### 8.5. Comparative Performance Results

| Metric | Hash Join | Nested Loop |
|---|---:|---:|
| Statistics target | 1000 | 1000 |
| Number of repeated executions | 3 | 3 |
| Mean execution time | 12.389 ms | 5.691 ms |
| Median execution time | 12.373 ms | 4.606 ms |
| Minimum execution time | 12.291 ms | 4.544 ms |
| Maximum execution time | 12.503 ms | 7.924 ms |
| Shared buffer reads | 0 | 0 |
| Joined records | 726 | 726 |
| Output records | 353 | 353 |

Based on the median execution times, the Nested Loop demonstrated:

- Approximately 62.77% lower execution time.
- Approximately 2.69 times faster execution.

The median was selected as the primary comparative statistic to reduce the influence of variability in individual executions.

These findings are specific to the tested query and environment.

### 8.6. Execution Strategy Interpretation

The Hash Join execution plan performed a sequential scan of all 112,650 records in `raw.order_items`.

In contrast, the Nested Loop performed 632 index searches using the existing composite primary key index.

Both strategies produced 726 joined records and 353 seller-level output records.

The Nested Loop benefited from the relatively small number of eligible orders and the availability of an existing index supporting targeted retrieval of matching order items.

Although PostgreSQL selected the Hash Join based on its estimated execution cost, the observed execution times favored the Nested Loop under the tested conditions.

This demonstrated that improved cardinality estimation does not necessarily guarantee improved execution performance.

## 9. Result Equivalence Validation

### 9.1. Validation Objective

Performance improvements must not compromise the correctness of analytical results.

Identical output row counts alone are insufficient to establish that two result sets contain identical values.

A record-level comparison was therefore conducted.

### 9.2. Temporary Result Tables

The analytical results obtained under the two planner configurations were stored in session-specific temporary tables:

- `hash_join_results`
- `nested_loop_results`

| Temporary table | Records |
|---|---:|
| `hash_join_results` | 353 |
| `nested_loop_results` | 353 |

Temporary tables allowed the results to be preserved for comparison without modifying the original dataset.

The table names identify the intended execution strategies based on the previously observed execution plans.

### 9.3. Bidirectional Comparison

The SQL set operator `EXCEPT ALL` was used to compare the stored result sets.

```sql
SELECT *
FROM hash_join_results

EXCEPT ALL

SELECT *
FROM nested_loop_results;
```

The comparison was subsequently reversed:

```sql
SELECT *
FROM nested_loop_results

EXCEPT ALL

SELECT *
FROM hash_join_results;
```

`EXCEPT ALL` was selected because it accounts for duplicate occurrences rather than comparing only distinct records.

Performing the comparison in both directions ensured that missing, additional, or different records could be identified regardless of which result set contained them.

### 9.4. Validation Results

| Validation | Differences |
|---|---:|
| Default configuration against alternative configuration | 0 |
| Alternative configuration against default configuration | 0 |

Both comparisons returned zero records.

The stored result sets were therefore confirmed to contain identical records, including duplicate multiplicities.

The validation covered all four analytical output columns.

This established result equivalence independently of output ordering.

## 10. Optimization Decisions

### 10.1. Common Table Expression

The CTE version was retained because it improved readability and maintainability without demonstrating a meaningful performance disadvantage.

### 10.2. Approval Timestamp Index

The B-tree index on `order_approved_at` was retained because it supported efficient timestamp range filtering and reduced unnecessary examination of order records.

Its usefulness should be reassessed as additional analytical workloads are developed.

### 10.3. Statistics Configuration

Increasing the statistics target to 1000 substantially improved cardinality estimation but also influenced the optimizer to select a slower execution strategy for the investigated query.

The experiment demonstrated that statistical accuracy and execution performance must be evaluated separately.

The optimal statistics configuration for the broader analytical workload remains subject to further evaluation.

### 10.4. Planner Configuration

The Hash Join configuration was restored after completing the diagnostic experiment:

```sql
RESET enable_hashjoin;

SHOW enable_hashjoin;
```

The configuration was confirmed to be `on`.

Disabling Hash Joins globally is not recommended based on the results of an isolated analytical query.

## 11. Summary of Performance Findings

| Experiment | Observed execution time |
|---|---:|
| Original query without approval timestamp index | 9.549 ms |
| CTE without approval timestamp index | 9.651 ms |
| CTE after index creation | 4.615 ms |
| CTE after refreshing table statistics | 4.490 ms |
| Initial Hash Join after increasing statistics target | 54.052 ms |
| Hash Join with cached data — median | 12.373 ms |
| Nested Loop with cached data — median | 4.606 ms |

The investigation demonstrated that:

- Query refactoring does not necessarily improve execution speed.
- Targeted indexing can reduce unnecessary data access.
- Refreshing statistics does not necessarily resolve cardinality estimation errors.
- Increasing statistical resolution can improve cardinality estimates.
- More accurate cardinality estimates do not necessarily produce faster execution plans.
- Cache conditions can substantially influence measured execution times.
- Alternative execution strategies should be evaluated empirically.
- Performance optimization must be accompanied by result correctness validation.

## 12. Analytical and Business Implications

Efficient analytical queries support the scalability and maintainability of data quality monitoring processes.

The investigation established a methodology for identifying inefficient execution operations, evaluating optimization alternatives, and validating analytical consistency.

Potential applications include:

- Recurring data quality monitoring.
- Investigation of additional timestamp anomaly windows.
- Seller-level operational analysis.
- Development of reusable analytical models.
- Future dashboard and reporting workloads.

The optimization investigation also demonstrated the importance of separating technical performance improvements from business interpretation.

Improving query execution efficiency does not establish the underlying cause of the chronological anomalies, but it supports more efficient investigation of those anomalies.

## 13. Limitations

The performance measurements were obtained in a local PostgreSQL environment using a static public dataset.

The following limitations apply:

- Execution times may vary according to hardware, server activity, and cache conditions.
- The repeated benchmarks included a limited number of executions.
- The initial indexing and statistics-refresh comparisons were based on individual executions.
- Shared buffer reads do not necessarily represent physical disk reads because operating system caching may also be involved.
- Estimated execution costs are relative planner cost units rather than execution times.
- The investigated approval window is not necessarily representative of other query workloads.
- The maintenance and storage costs of the additional index were not quantitatively evaluated.
- The broader impact of the increased statistics target was not evaluated across multiple analytical queries.
- Result equivalence validation established equality between stored outputs but did not independently capture the execution plans used during temporary table creation.
- The original pre-index execution plan cannot be reproduced simply by rerunning the query after index creation.

Consequently, the findings should be interpreted as experimental results specific to the investigated analytical query rather than universal database optimization recommendations.

## 14. SQL References

**Data quality investigation and seller-level analysis:**

`sql/analysis/02_data_quality_checks.sql`

**Query performance investigation and result equivalence validation:**

`sql/analysis/03_performance_optimization.sql`

**Related documentation:**

`docs/en/data_quality_report.md`