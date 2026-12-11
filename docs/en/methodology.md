# Methodology

## Methodological Objective

This project adopts a complete data analytics workflow using PostgreSQL, SQL, and Power BI, covering data understanding and validation, analytical modeling, performance indicator visualization, and business insight generation.

The methodology prioritizes data reliability, traceability of analytical decisions, result validation, query efficiency, and critical interpretation of evidence.

The project is developed incrementally, allowing the findings from each stage to inform decisions in subsequent stages.

# Project Stages

## 1. Data Understanding

### 1.1. Initial Exploration

- Initial dataset exploration.
- Identification of tables and their respective attributes.
- Understanding of the business context.
- Identification of primary keys and table relationships.
- Assessment of data granularity.
- Preliminary definition of business metrics.
- Identification of dataset limitations.

### 1.2. Structural Validation

Structural validation encompasses:

- Record counting.
- Primary key uniqueness verification.
- Identification of missing values.
- Assessment of table relationships.
- Identification of potential duplicates.
- Assessment of data type consistency.

Understanding data granularity and relationship cardinality is essential to prevent duplication and distortions when constructing analytical queries.

## 2. ETL, Data Cleaning, and Data Quality

### 2.1. Data Architecture

The project adopts a layered data architecture:

| Layer | Purpose |
|---|---|
| Raw | Storage and preservation of original data |
| Staging | Standardization, treatment, and flagging of inconsistencies |
| Analytical | Provision of data and metrics for analysis and visualization |

The CSV files were imported into PostgreSQL, establishing the `raw` layer.

The staging and analytical layers will be developed progressively based on the requirements identified during the investigations.

### 2.2. Data Treatment

Data treatment encompasses:

- Assessment and context-specific treatment of missing values.
- Data type standardization.
- Identification and flagging of inconsistencies.
- Validation of chronological event integrity.
- Definition of metric eligibility criteria.
- Creation of derived metrics.

Original records will be preserved in the `raw` layer.

The identification of an inconsistency does not necessarily require excluding the affected record from all analyses. Treatment decisions will be established according to the requirements of each metric.

Missing or inconsistent values will not be corrected or imputed without supporting evidence.

### 2.3. Metric Validation

Business metrics are evaluated according to their definitions, granularity, eligible populations, and interpretation.

During the delivery performance investigation, differences were identified between calculations based on full timestamps and calculations based on calendar dates.

Revising the calculation logic demonstrated the importance of:

- Explicitly defining eligibility criteria.
- Selecting the appropriate temporal granularity.
- Validating the denominators used in calculations.
- Comparing results before and after methodological adjustments.
- Documenting the implications of analytical decisions.

### 2.4. Anomaly Investigation

The investigation of inconsistencies follows a progressive approach:

1. Identification of the inconsistency condition.
2. Quantification of affected records.
3. Assessment of temporal distribution.
4. Identification of anomaly concentrations.
5. Definition of the investigation population.
6. Detailed record-level analysis.
7. Investigation of potential patterns and associations.
8. Formulation of hypotheses.
9. Definition of data treatment strategies.
10. Documentation of limitations.

Hypotheses are distinguished from confirmed findings to avoid causal attribution without sufficient evidence.

## 3. Analytical Modeling

### 3.1. Model Development

Analytical modeling will be developed according to the requirements identified during data validation and exploration.

Planned activities include:

- Creation of analytical tables.
- Construction of SQL views.
- Definition of key performance indicators (KPIs).
- Development of reusable metrics.
- Definition of model granularity.
- Establishment of relationships appropriate to analytical requirements.

### 3.2. Analytical Query Development

SQL queries are developed according to the relational structure of the data and business requirements.

The techniques used during the completed investigations include:

| SQL technique | Application |
|---|---|
| `JOIN` | Integration of information from multiple tables |
| `GROUP BY` | Aggregation of records at different levels of granularity |
| `COUNT(DISTINCT)` | Prevention of duplicate counting |
| `CASE` | Conditional classification and anomaly identification |
| Conditional aggregation | Calculation of metrics for specific populations |
| CTE | Organization and separation of analytical logic |
| Window functions | Calculation of proportions relative to the total population |
| `PERCENTILE_CONT()` | Median calculation |
| Timestamp operations | Evaluation of time intervals and chronological inconsistencies |
| `EXCEPT ALL` | Validation of equivalence between result sets |

The selection of techniques considers result correctness, readability, maintainability, and query performance.

### 3.3. Granularity Control

Integrating tables with one-to-many relationships requires particular attention to record multiplication following join operations.

During the seller-level investigation, distinct order counts were used to prevent multiple items belonging to the same order from inflating analytical metrics.

The limitations of metric additivity were also considered when individual orders were associated with multiple sellers.

### 3.4. Query Performance Optimization

Query performance is evaluated using PostgreSQL execution plan analysis:

```sql
EXPLAIN (ANALYZE, BUFFERS)
```

The optimization methodology encompasses:

1. Recording the initial execution plan.
2. Identifying data access, join, and aggregation operations.
3. Comparing estimated and actual cardinalities.
4. Identifying indexing opportunities.
5. Evaluating the impact of refreshing statistics.
6. Investigating the resolution of planner statistics.
7. Comparing alternative join strategies.
8. Conducting repeated benchmarks.
9. Assessing the influence of cache conditions.
10. Validating result equivalence.
11. Documenting decisions and limitations.

The completed investigation evaluated the creation of a B-tree index, the refreshing of statistics, adjustments to the statistics target, and the comparison between Hash Join and Nested Loop strategies.

Planner configuration adjustments were used for experimental and diagnostic purposes.

Performance results are interpreted according to the specific characteristics of the query, dataset, and execution environment.

### 3.5. Result Equivalence Validation

Query optimization must preserve the correctness of analytical results.

The completed validation used temporary tables to store results obtained under different planner configurations.

The result sets were compared using the `EXCEPT ALL` operator in both directions.

This approach identifies missing, additional, or differing records while accounting for duplicate multiplicities.

Result equivalence is evaluated independently of record ordering.

Execution time comparisons do not replace result correctness validation.

## 4. Exploratory Data Analysis

### 4.1. Temporal Analysis

Temporal investigations use different levels of granularity to identify trends, concentrations, and atypical behavior.

During the investigation of order approval anomalies, aggregations were performed by:

- Month.
- Calendar date.
- Hour.
- Minute.

Progressively narrowing the temporal granularity allowed a specific investigation window to be identified.

Time intervals were defined using inclusive lower boundaries and exclusive upper boundaries, preventing overlaps between consecutive periods.

The investigation population was defined according to the analytical question, avoiding temporal restrictions that could exclude relevant records.

### 4.2. Descriptive Statistical Analysis

Descriptive statistical analysis was used to assess the magnitude and distribution of timestamp discrepancies.

The measures used included:

- Observation count.
- Minimum value.
- Maximum value.
- Arithmetic mean.
- Median.
- Absolute frequencies.
- Relative frequencies.

The comparison between the mean and median was used to investigate the potential influence of larger values on measures of central tendency.

The frequency distribution was constructed using time interval categories defined for exploratory purposes.

These categories do not necessarily represent official operational thresholds or service-level agreements.

### 4.3. Relational Analysis and Segmentation

Integrating multiple tables allows patterns to be investigated that cannot be identified exclusively through the analysis of a single source.

The seller-level investigation used information from the `raw.orders` and `raw.order_items` tables.

Both absolute anomaly counts and relative anomaly rates were considered, avoiding interpretations based exclusively on order volume.

Segmented results must be interpreted according to the investigation population, the denominators used, and the limitations of the data.

### 4.4. Planned Business Analyses

Subsequent exploratory data analysis stages will encompass:

- Sales trend analysis.
- Logistics performance analysis.
- Customer satisfaction analysis.
- Cancellation analysis.
- Regional performance analysis.
- Seller performance analysis.
- Product and category analysis.
- Payment and revenue analysis.

These investigations will be developed using the data quality and eligibility criteria established during previous stages.

## 5. Data Visualization

Power BI dashboards will be developed after the analytical models have been consolidated and the business metrics validated.

Planned visualizations include:

- Executive KPIs.
- Sales analysis.
- Logistics efficiency.
- Customer satisfaction.
- Seller performance.
- Regional performance.
- Data quality monitoring.

Dashboard development will consider:

- Consistency of indicator definitions.
- Clarity in communicating results.
- Suitability of visualizations for business questions.
- Opportunities for data segmentation and exploration.
- Traceability between displayed metrics and their sources.
- Documentation of eligibility criteria.

## 6. Insights and Recommendations

### 6.1. Interpretation of Results

The interpretation of results considers the business context, data quality, and methodological limitations.

Findings are classified according to their nature:

| Classification | Description |
|---|---|
| Confirmed evidence | Finding directly supported by the data and completed validations |
| Hypothesis | Potential explanation requiring further investigation |
| Limitation | Constraint affecting the interpretation or scope of findings |
| Recommendation | Proposed action supported by available evidence |

The identification of associations or anomaly concentrations does not independently establish causality.

### 6.2. Business Recommendations

Business insight generation encompasses:

- Identification of potential operational problems.
- Identification of improvement opportunities.
- Assessment of performance indicator reliability.
- Prioritization of further investigations.
- Evidence-based strategic recommendations.
- Suggestions for improving business processes.

Recommendations must be proportionate to the available evidence, avoiding conclusions that exceed the explanatory capabilities of the dataset.

### 6.3. Documentation and Traceability

Queries, methodological decisions, findings, and limitations are documented throughout project development.

Documentation is maintained in English and Brazilian Portuguese.

The organization of SQL scripts and reports enables the progression of investigations to be tracked and the procedures used to obtain results to be identified.

Performance benchmarks document the experimental conditions and historically observed results without assuming that identical execution times will be reproduced in other environments.

## 7. Development Status

The project is under incremental development.

| Stage | Status |
|---|---|
| Initial data understanding | Completed |
| Data import into PostgreSQL | Completed |
| Initial structural and exploratory validation | Completed |
| Initial data quality investigation | Completed |
| Chronological approval anomaly investigation | Completed |
| Statistical analysis of timestamp discrepancies | Completed |
| Seller-level relational investigation | Completed |
| Query performance investigation | Completed |
| Result equivalence validation | Completed |
| Full staging layer implementation | Planned |
| Analytical model consolidation | Planned |
| Additional exploratory business analyses | Planned |
| Power BI dashboard development | Planned |
| Consolidation of business recommendations | Planned |

The completion of the initial investigations does not imply the definitive conclusion of data validation and quality assurance activities. Additional checks may be required as subsequent analyses are developed.

## 8. Internal References

### Documentation

- `docs/en/business_problem.md`
- `docs/en/dataset_overview.md`
- `docs/en/data_dictionary.md`
- `docs/en/data_quality_report.md`
- `docs/en/performance_optimization_report.md`

### SQL Scripts

- `sql/analysis/01_data_validation.sql`
- `sql/analysis/02_data_quality_checks.sql`
- `sql/analysis/03_performance_optimization.sql`