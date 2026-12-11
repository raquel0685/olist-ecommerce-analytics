# Brazilian E-Commerce Analytics | Olist

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-SQL-4169E1)
![Power BI](https://img.shields.io/badge/Power%20BI-Visualization-F2C811)
![Status](https://img.shields.io/badge/Status-In%20Development-orange)
![Documentation](https://img.shields.io/badge/Documentation-EN%20%7C%20PT--BR-blue)

## 1. Project Overview

An end-to-end data analytics project using the Brazilian E-Commerce Public Dataset by Olist, developed with PostgreSQL, SQL, and Power BI.

The project investigates business performance across sales, logistics, customer satisfaction, and seller operations, with particular emphasis on data quality, analytical reliability, and SQL query performance.

Rather than treating data cleaning as a purely technical preprocessing task, the project investigates inconsistencies, evaluates their analytical implications, and establishes evidence-based treatment decisions before developing business performance indicators.

## 2. Business Objectives

- Evaluate sales performance and temporal trends.
- Assess logistics efficiency and delivery performance.
- Investigate customer satisfaction and order cancellations.
- Analyze regional and seller-level performance.
- Identify data quality issues that may compromise business indicators.
- Develop reliable and reusable analytical metrics.
- Provide evidence-based business recommendations.

## 3. Dataset

**Source:** Brazilian E-Commerce Public Dataset by Olist.

The dataset contains historical information about approximately 100,000 orders placed through the Olist marketplace.

| Dataset | Description |
|---|---|
| Customers | Customer identification and geographic information |
| Orders | Order status and lifecycle timestamps |
| Order Items | Products, sellers, prices, and freight values |
| Order Payments | Payment methods, installments, and payment values |
| Order Reviews | Customer satisfaction scores and reviews |
| Products | Product attributes and categories |
| Sellers | Seller identification and geographic information |
| Geolocation | Geographic coordinates and postal codes |
| Product Category Translation | Portuguese-to-English category translations |

The relational structure enables multi-table investigations across different levels of analytical granularity.

## 4. Technology Stack

| Technology | Application |
|---|---|
| PostgreSQL | Relational database management |
| SQL | Data validation, transformation, analysis, and optimization |
| pgAdmin 4 | Database administration and execution plan analysis |
| Visual Studio Code | SQL development and technical documentation |
| Power BI | Analytical modeling and dashboard development — planned |
| Git and GitHub | Version control and project documentation |
| Markdown | Bilingual technical documentation |

## 5. Analytical Architecture

The project adopts a layered analytical architecture.

```text
Source CSV Files
       |
       v
PostgreSQL — Raw Layer
       |
       v
Data Validation and Quality Investigation
       |
       v
Staging Layer
       |
       v
Analytical Models and SQL Views
       |
       v
Power BI Dashboards
       |
       v
Business Insights and Recommendations
```

The original data is preserved in the raw layer. Data treatment and analytical eligibility decisions are established according to the requirements of individual business metrics.

The staging, analytical modeling, and visualization layers will be developed progressively.

## 6. Completed Investigations

### 6.1. Data Quality and Metric Validation

The initial investigation identified inconsistencies between order statuses and customer delivery timestamps.

| Identified inconsistency | Records |
|---|---:|
| Delivered orders without a customer delivery timestamp | 8 |
| Canceled orders with a customer delivery timestamp | 6 |
| Total | 14 |

Additional investigation demonstrated that delivery performance indicators were sensitive to temporal granularity and metric eligibility criteria.

| Metric | Initial calculation | Revised calculation |
|---|---:|---:|
| Eligible orders | 96,476 | 96,470 |
| Late deliveries | 7,827 | 6,534 |
| Late delivery rate | 8.11% | 6.77% |

The revised methodology reduced the reported late delivery rate by **1.34 percentage points**.

This finding demonstrates the importance of validating metric definitions before using them to evaluate operational performance.

### 6.2. Chronological Anomaly Investigation

A chronological inconsistency was identified in orders where the recorded approval timestamp occurred after the timestamp indicating receipt by the carrier.

```sql
order_approved_at > order_delivered_carrier_date
```

A progressive temporal investigation was conducted using monthly, daily, hourly, and minute-level aggregations.

The investigation identified a concentration of anomalies within the following approval window:

**July 5, 2018 — 16:00 to 17:00**

| Metric | Result |
|---|---:|
| Orders within the approval window | 634 |
| Orders with valid carrier timestamps | 632 |
| Orders presenting chronological anomalies | 446 |
| Anomaly rate among evaluable orders | 70.57% |
| Anomalies involving earlier carrier receipt dates | 231 |
| Same-day chronological anomalies | 215 |

The investigation identified patterns consistent with a potential delay in approval timestamp recording or batch synchronization.

However, the dataset does not contain sufficient operational evidence to establish the underlying cause.

### 6.3. Descriptive Statistical Analysis

The 215 same-day chronological anomalies were analyzed to assess the magnitude and distribution of timestamp discrepancies.

| Statistical measure | Result |
|---|---:|
| Minimum discrepancy | 00:13:15 |
| Maximum discrepancy | 08:54:36 |
| Mean discrepancy | Approximately 02:54:51 |
| Median discrepancy | 02:15:07 |

A frequency distribution was developed using conditional classification and window functions.

| Timestamp discrepancy | Orders | Relative frequency |
|---|---:|---:|
| Less than 1 hour | 21 | 9.77% |
| 1 to less than 2 hours | 62 | 28.84% |
| 2 to less than 4 hours | 80 | 37.21% |
| 4 to less than 6 hours | 36 | 16.74% |
| 6 hours or more | 16 | 7.44% |
| Total | 215 | 100.00% |

The results demonstrate that the discrepancies were not limited to minor timestamp differences.

### 6.4. Seller-Level Relational Analysis

The investigation was extended to seller-level analysis by integrating the `raw.orders` and `raw.order_items` tables.

The analytical query incorporated:

- Multi-table joins.
- Common Table Expressions (CTEs).
- Conditional aggregation.
- Distinct order counting.
- Seller-level anomaly rates.
- Granularity and cardinality control.

The resulting dataset contained **353 seller-level records**.

Distinct order counting was used to prevent multiple items associated with the same order from inflating seller-level metrics.

The investigation also considered the limitations of metric additivity when an individual order was associated with multiple sellers.

Seller-level associations do not establish seller responsibility for the identified anomalies.

### 6.5. SQL Query Performance Optimization

The seller-level analytical query was evaluated using PostgreSQL execution plans:

```sql
EXPLAIN (ANALYZE, BUFFERS)
```

The optimization investigation included:

- Baseline execution plan analysis.
- B-tree index creation.
- Estimated versus actual cardinality analysis.
- Statistics refresh.
- Column-specific statistics target adjustment.
- Hash Join and Nested Loop comparison.
- Repeated execution benchmarks.
- Shared buffer and cache analysis.
- Result equivalence validation.

#### Index Optimization

| Metric | Before indexing | After indexing |
|---|---:|---:|
| Execution time | 9.651 ms | 4.615 ms |
| Estimated total cost | 3382.74 | 82.30 |

**Observed execution time reduction: 52.18%.**

These measurements represent individual executions.

#### Cardinality Estimation

Increasing the column-specific statistics target from 100 to 1000 substantially improved cardinality estimation.

| Metric | Before adjustment | After adjustment |
|---|---:|---:|
| Estimated rows | 7 | 566 |
| Actual rows | 634 | 634 |
| Absolute percentage estimation error | 98.90% | 10.73% |

Despite the improved cardinality estimation, the optimizer selected a less efficient join strategy for the investigated query.

This demonstrates that more accurate cardinality estimates do not necessarily guarantee faster query execution.

#### Join Strategy Benchmark

| Metric | Hash Join | Nested Loop |
|---|---:|---:|
| Run 1 | 12.373 ms | 7.924 ms |
| Run 2 | 12.503 ms | 4.606 ms |
| Run 3 | 12.291 ms | 4.544 ms |
| Mean execution time | 12.389 ms | 5.691 ms |
| Median execution time | 12.373 ms | 4.606 ms |

**Median-based execution time reduction: 62.77%.**

**Median-based speedup: 2.69x.**

The alternative Nested Loop strategy demonstrated better execution performance under the tested conditions.

These findings are specific to the investigated query, dataset, hardware, and cache conditions. They do not constitute a general recommendation to disable Hash Join.

### 6.6. Result Equivalence Validation

Performance optimization was accompanied by analytical correctness validation.

Results obtained under different planner configurations were stored in temporary tables and compared using bidirectional `EXCEPT ALL` operations.

| Validation | Result |
|---|---:|
| Default configuration result records | 353 |
| Alternative configuration result records | 353 |
| Differences: default minus alternative | 0 |
| Differences: alternative minus default | 0 |

The validation confirmed equivalence between the stored result sets, including duplicate multiplicities.

## 7. Technical Skills Demonstrated

| Competency | Practical application |
|---|---|
| Relational databases | PostgreSQL database structure and table relationships |
| SQL joins | Integration of order and order item data |
| Aggregations | Temporal and seller-level metrics |
| Conditional aggregation | Identification and quantification of anomalies |
| CTEs | Readable and maintainable analytical queries |
| Window functions | Relative frequency calculations |
| Descriptive statistics | Mean, median, range, and frequency distributions |
| Temporal analysis | Timestamp validation and interval calculations |
| Data quality | Consistency checks and metric eligibility |
| Query optimization | Indexing and execution plan analysis |
| Database statistics | Cardinality estimation and planner behavior |
| Benchmarking | Repeated execution and performance comparison |
| Result validation | Bidirectional set comparison |
| Technical documentation | Reproducible analytical logic and documented limitations |
| Business analysis | Interpretation of operational and analytical implications |

## 8. Repository Structure

```text
olist-ecommerce-analytics/
|
|-- assets/
|
|-- data/
|   |-- raw/
|   |-- cleaned/
|
|-- docs/
|   |-- en/
|   |   |-- business_problem.md
|   |   |-- dataset_overview.md
|   |   |-- data_dictionary.md
|   |   |-- methodology.md
|   |   |-- data_quality_report.md
|   |   |-- performance_optimization_report.md
|   |
|   |-- pt-br/
|       |-- business_problem.md
|       |-- dataset_overview.md
|       |-- data_dictionary.md
|       |-- methodology.md
|       |-- data_quality_report.md
|       |-- performance_optimization_report.md
|
|-- sql/
|   |-- schema/
|   |-- imports/
|   |-- cleaning/
|   |-- analysis/
|   |   |-- 01_data_validation.sql
|   |   |-- 02_data_quality_checks.sql
|   |   |-- 03_performance_optimization.sql
|   |
|   |-- views/
|
|-- powerbi/
|-- reports/
|
|-- README.md
```

## 9. Technical Documentation

Detailed documentation is maintained in English and Brazilian Portuguese.

| Document | English | Português |
|---|---|---|
| Business Problem | [EN](docs/en/business_problem.md) | [PT-BR](docs/pt-br/business_problem.md) |
| Dataset Overview | [EN](docs/en/dataset_overview.md) | [PT-BR](docs/pt-br/dataset_overview.md) |
| Data Dictionary | [EN](docs/en/data_dictionary.md) | [PT-BR](docs/pt-br/data_dictionary.md) |
| Methodology | [EN](docs/en/methodology.md) | [PT-BR](docs/pt-br/methodology.md) |
| Data Quality Report | [EN](docs/en/data_quality_report.md) | [PT-BR](docs/pt-br/data_quality_report.md) |
| Performance Optimization Report | [EN](docs/en/performance_optimization_report.md) | [PT-BR](docs/pt-br/performance_optimization_report.md) |

### SQL Scripts

- [Initial Data Validation](sql/analysis/01_data_validation.sql)
- [Data Quality Investigation](sql/analysis/02_data_quality_checks.sql)
- [Performance Optimization](sql/analysis/03_performance_optimization.sql)

## 10. Project Roadmap

### Phase 1 — Data Understanding, Quality, and SQL Performance

- [x] Dataset exploration
- [x] Relational database creation
- [x] CSV data import
- [x] Initial structural validation
- [x] Data quality investigation
- [x] Delivery performance metric validation
- [x] Chronological anomaly investigation
- [x] Descriptive statistical analysis
- [x] Seller-level relational analysis
- [x] SQL query performance optimization
- [x] Result equivalence validation
- [x] Bilingual technical documentation

### Phase 2 — Data Transformation and Analytical Modeling

- [ ] Staging layer implementation
- [ ] Data quality flag implementation
- [ ] Analytical SQL views
- [ ] Reusable business metrics
- [ ] Analytical model consolidation

### Phase 3 — Business Performance Analysis

- [ ] Sales and revenue analysis
- [ ] Logistics performance analysis
- [ ] Customer satisfaction analysis
- [ ] Order cancellation analysis
- [ ] Seller performance analysis
- [ ] Regional performance analysis
- [ ] Product and category analysis
- [ ] Payment analysis

### Phase 4 — Power BI and Business Recommendations

- [ ] Analytical data model
- [ ] DAX measures
- [ ] Executive dashboard
- [ ] Logistics dashboard
- [ ] Sales dashboard
- [ ] Customer satisfaction dashboard
- [ ] Seller performance dashboard
- [ ] Consolidated business recommendations

## 11. Analytical Principles

The project is guided by the following principles:

- Preserve original source data.
- Validate metrics before interpreting business performance.
- Understand data granularity before joining tables.
- Distinguish confirmed evidence from hypotheses.
- Avoid unsupported causal conclusions.
- Evaluate query performance without compromising analytical correctness.
- Document methodological decisions and limitations.
- Develop maintainable and reusable analytical solutions.

## 12. Business Value

The completed investigations demonstrate how data quality issues and methodological decisions can influence business performance indicators.

The project establishes a foundation for:

- More reliable operational reporting.
- Consistent logistics performance measurement.
- Identification and monitoring of timestamp anomalies.
- Improved analytical query efficiency.
- Evidence-based operational investigations.
- Reliable downstream analytical models and dashboards.

These are potential applications of the analytical findings rather than measured improvements implemented within Olist's operations.

---

# Projeto de Análise de Dados de E-Commerce Brasileiro | Olist

## Visão Geral

Projeto de análise de dados utilizando PostgreSQL, SQL e Power BI, desenvolvido a partir do conjunto de dados público de e-commerce brasileiro da Olist.

O projeto tem como objetivo investigar a satisfação dos clientes, a eficiência logística, o desempenho de vendas e a performance dos vendedores, com ênfase na qualidade dos dados, na confiabilidade analítica e na otimização de consultas SQL.

## Principais Investigações Concluídas

- Validação estrutural e relacional dos dados.
- Investigação de inconsistências entre status e datas de entrega.
- Validação dos critérios de cálculo dos indicadores logísticos.
- Investigação temporal de anomalias cronológicas.
- Análise estatística descritiva.
- Análise relacional por vendedor.
- Otimização de consultas SQL.
- Análise de planos de execução do PostgreSQL.
- Avaliação de índices e estatísticas do planejador.
- Comparação de estratégias de junção.
- Validação da equivalência dos resultados.

## Principais Resultados

| Indicador | Resultado |
|---|---:|
| Inconsistências entre status e datas de entrega | 14 |
| Taxa inicial de entregas atrasadas | 8,11% |
| Taxa revisada de entregas atrasadas | 6,77% |
| Anomalias cronológicas na janela investigada | 446 |
| Taxa de anomalias entre pedidos avaliáveis | 70,57% |
| Registros na análise por vendedor | 353 |
| Redução observada do tempo de execução após indexação | 52,18% |
| Redução do tempo mediano na comparação de estratégias de junção | 62,77% |
| Diferenças entre os conjuntos de resultados comparados | 0 |

## Documentação em Português

- [Problema de Negócio](docs/pt-br/business_problem.md)
- [Visão Geral do Dataset](docs/pt-br/dataset_overview.md)
- [Dicionário de Dados](docs/pt-br/data_dictionary.md)
- [Metodologia](docs/pt-br/methodology.md)
- [Relatório de Qualidade dos Dados](docs/pt-br/data_quality_report.md)
- [Relatório de Otimização de Desempenho](docs/pt-br/performance_optimization_report.md)

## Status do Projeto

Em desenvolvimento incremental.

A primeira fase, dedicada à compreensão dos dados, investigação inicial da qualidade e otimização de consultas SQL, foi concluída.

As próximas etapas contemplam a implementação das camadas analíticas, análises complementares de negócio e desenvolvimento dos dashboards no Power BI.

---

**Project type:** Independent Data Analytics Portfolio Project

**Dataset:** Brazilian E-Commerce Public Dataset by Olist

**Documentation languages:** English and Brazilian Portuguese