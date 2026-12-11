# Data Quality Report

## 1. Objective

This document records the data quality issues identified during the exploratory and validation stages of the Olist E-commerce Analytics Project, including their analytical implications, investigation methods, treatment decisions, and limitations.

## 2. Orders Table

**Source:** `raw.orders`

**Total records:** 99,441

### 2.1. Delivery Status and Date Inconsistencies

Two inconsistencies were identified during the validation of order statuses and customer delivery dates.

| Data quality issue | Affected records |
|---|---:|
| Delivered orders without a customer delivery date | 8 |
| Canceled orders with a customer delivery date | 6 |
| Total | 14 |

### 2.2. Investigation of Canceled Orders

A record-level investigation of the six canceled orders with recorded delivery dates revealed that:

- Five orders were delivered before their estimated delivery dates.
- One order was delivered 12 calendar days late.
- Five orders were purchased in October 2016.
- One order was purchased in February 2018.

Delivery delays alone cannot explain all six cancellations.

Further investigation using customer reviews, payment records, product information, and seller data may provide additional insights.

### 2.3. Data Treatment Decision

All original records will be preserved in the raw schema.

Inconsistent records will be flagged in the staging layer and excluded from delivery performance indicators where their inclusion would compromise analytical reliability.

These records will remain available for cancellation analysis and further investigation.

Missing delivery dates will not be imputed, and order statuses will not be modified without supporting evidence.

### 2.4. Delivery Performance Metric Validation

The initial late delivery calculation compared full timestamps. However, estimated delivery dates were recorded at midnight, potentially misclassifying orders delivered on their expected calendar date as late.

The calculation was revised to compare calendar dates and apply explicit eligibility criteria.

| Metric | Initial calculation | Revised calculation |
|---|---:|---:|
| Eligible orders | 96,476 | 96,470 |
| Late deliveries | 7,827 | 6,534 |
| Late delivery rate | 8.11% | 6.77% |

The revised calculation represents a reduction of 1.34 percentage points in the reported late delivery rate.

Because both the date comparison and eligibility criteria were revised, the entire difference cannot be attributed exclusively to timestamp conversion.

## 3. Order Approval Timestamp Investigation

### 3.1. Identification of Chronological Inconsistencies

An additional data quality issue was identified during the validation of the chronological sequence of order lifecycle events.

Under the expected operational sequence, an order should be approved before being handed over to the carrier.

However, records were identified in which:

`order_approved_at > order_delivered_carrier_date`

The `order_delivered_carrier_date` field represents the date and time at which the order was handed over to the logistics carrier, rather than the date of delivery to the customer.

These records were classified as chronological timestamp anomalies.

The observed inconsistencies do not necessarily establish that the physical events occurred in the recorded sequence, as they may reflect discrepancies in event registration or synchronization.

### 3.2. Temporal Investigation

The investigation progressively examined the distribution of anomalies across different temporal granularities:

- Month
- Calendar date
- Hour
- Minute

This approach identified a concentration of anomalies within a specific approval window on July 5, 2018, between 16:00 and 17:00.

A focused investigation was conducted using an inclusive lower timestamp boundary and an exclusive upper timestamp boundary.

The population was selected according to the order approval timestamp, without restricting the original purchase date.

This decision preserved orders purchased on earlier dates that may have been affected by a common approval-recording event.

### 3.3. Investigation Population

| Metric | Result |
|---|---:|
| Total orders approved within the investigated window | 634 |
| Orders with missing carrier timestamps | 2 |
| Orders eligible for chronological comparison | 632 |
| Orders with chronological anomalies | 446 |
| Orders without chronological anomalies | 186 |
| Anomaly rate among all selected orders | 70.35% |
| Anomaly rate among eligible orders | 70.57% |

The two records with missing carrier timestamps were excluded from the chronological comparison because their event sequence could not be evaluated.

The eligible population was used as the denominator for subsequent anomaly rate calculations.

### 3.4. Purchase Date Distribution

The orders included in the investigated approval window originated from purchases made between June 29 and July 5, 2018.

The presence of orders purchased on multiple calendar dates within the same approval window suggests that the concentration was not exclusively associated with purchases made on July 5.

This observation supported further investigation into a potential accumulation or delayed registration of approval events.

### 3.5. Carrier Handover Date Distribution

The 446 anomalous orders were further investigated according to their recorded carrier handover dates.

| Carrier handover date | Anomalous orders |
|---|---:|
| July 3, 2018 | 51 |
| July 4, 2018 | 180 |
| July 5, 2018 | 215 |
| Total | 446 |

Of the anomalous orders:

- 231 orders (51.79%) had recorded carrier handovers on calendar dates preceding their approval date.
- 215 orders (48.21%) had recorded carrier handovers on the same calendar date as their approval.

The preceding-date anomalies demonstrate that the chronological inconsistency was not limited to minor differences between timestamps recorded within the same day.

### 3.6. Same-Day Timestamp Discrepancy Analysis

The 215 same-day anomalies were isolated to evaluate the magnitude of the differences between the recorded approval and carrier handover timestamps.

The discrepancy was calculated as:

`order_approved_at - order_delivered_carrier_date`

Descriptive statistics were calculated using PostgreSQL aggregate functions and the ordered-set aggregate function `PERCENTILE_CONT()`.

| Statistic | Result |
|---|---:|
| Anomalous orders | 215 |
| Minimum discrepancy | 00:13:15 |
| Maximum discrepancy | 08:54:36 |
| Mean discrepancy | 02:54:51 |
| Median discrepancy | 02:15:07 |

The mean exceeded the median by approximately 39 minutes and 44 seconds.

This difference suggests that larger discrepancies may have influenced the mean, supporting further examination of the distribution rather than relying exclusively on a single measure of central tendency.

### 3.7. Frequency Distribution of Same-Day Discrepancies

A conditional classification using a SQL `CASE` expression was implemented to group the discrepancies into time intervals.

A window function was used to calculate the percentage represented by each category relative to the total number of same-day anomalies.

| Discrepancy category | Anomalous orders | Percentage |
|---|---:|---:|
| Less than 1 hour | 21 | 9.77% |
| 1 to less than 2 hours | 62 | 28.84% |
| 2 to less than 4 hours | 80 | 37.21% |
| 4 to less than 6 hours | 36 | 16.74% |
| 6 hours or more | 16 | 7.44% |
| Total | 215 | 100.00% |

The distribution revealed that:

- 90.23% of the discrepancies were at least one hour.
- 66.05% were between one and less than four hours.
- 24.19% were at least four hours.
- 7.44% were six hours or longer.

These findings indicate that most same-day anomalies involved substantial timestamp differences rather than discrepancies of only a few minutes.

The categories were defined for exploratory purposes and do not represent official operational thresholds or service-level agreements.

### 3.8. Seller-Level Investigation

**Sources:**

- `raw.orders`
- `raw.order_items`

A seller-level investigation was conducted to assess whether the anomalies were concentrated among individual sellers or distributed across the investigated seller population.

The tables were combined using an `INNER JOIN` on `order_id`.

Because the relationship between orders and order items is one-to-many, `COUNT(DISTINCT order_id)` was used to prevent multiple items belonging to the same order from inflating seller-level order counts.

Conditional aggregation was implemented to calculate the number of anomalous orders associated with each seller.

A Common Table Expression (CTE) was used to separate the aggregation stage from the subsequent anomaly rate calculation.

The resulting metrics included:

- Seller identifier
- Total eligible orders associated with each seller
- Total anomalous orders associated with each seller
- Seller-level anomaly rate

The query returned 353 seller-level records.

Both absolute anomaly counts and relative anomaly rates were considered necessary because sellers with higher order volumes may naturally exhibit higher absolute anomaly counts.

Orders associated with multiple sellers may contribute to the metrics of more than one seller. Consequently, seller-level order counts are not necessarily additive at the overall order level.

### 3.9. Working Hypothesis

The temporal concentration of approval anomalies, the presence of purchases originating from multiple calendar dates, and the magnitude of the timestamp discrepancies are consistent with a potential backlog or delayed registration of order approval events.

Possible explanations include:

- Delayed synchronization between operational systems.
- Batch processing of accumulated approval records.
- Delayed registration of previously completed approval events.
- Inconsistencies in the integration of payment and logistics information.

These explanations represent working hypotheses rather than confirmed root causes.

The available evidence does not establish whether the inconsistencies originated in the operational workflow, the event registration process, or the subsequent integration of data.

### 3.10. Data Treatment Decision

All original approval and carrier handover timestamps will be preserved in the raw schema.

Chronological inconsistencies will be flagged in the staging layer to support traceability and subsequent analysis.

Affected records will be excluded from operational duration calculations when the inconsistent timestamps would produce invalid or misleading results.

However, these records will remain available for analyses that do not depend on the chronological relationship between approval and carrier handover.

No timestamps will be corrected, replaced, or imputed without supporting evidence.

## 4. Analytical and Business Implications

The identified inconsistencies may compromise the reliability of operational performance indicators, particularly those associated with:

- Order approval processing time.
- Time between approval and carrier handover.
- Seller fulfillment performance.
- Operational bottleneck identification.
- Delivery performance monitoring.

Incorrect attribution of timestamp anomalies to individual sellers could lead to misleading performance evaluations and inappropriate operational decisions.

The investigation establishes a foundation for defining metric-specific eligibility criteria, implementing data quality flags, and prioritizing further investigation of potential system integration issues.

The proposed treatment preserves the analytical value of unaffected fields while preventing unreliable timestamps from distorting relevant performance indicators.

## 5. Limitations

The dataset does not provide:

- Cancellation timestamps.
- Cancellation reasons.
- System event logs.
- Approval processing or synchronization logs.
- Historical records of timestamp modifications.
- Information about the internal integration architecture.

Therefore, the underlying causes of the identified inconsistencies cannot be conclusively established.

The concentrated approval window was selected for a focused investigation and should not be considered representative of the entire dataset.

Seller-level anomaly rates calculated within this window should not be interpreted as historical seller performance indicators.

The findings support further investigation and data quality treatment but do not establish operational responsibility or a confirmed system failure.

## 6. SQL References

**Data validation:**

`sql/analysis/01_data_validation.sql`

**Data quality investigation:**

`sql/analysis/02_data_quality_checks.sql`

**Query performance optimization and result consistency validation:**

`sql/analysis/03_performance_optimization.sql`