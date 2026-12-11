-- =========================================
-- NULL CHECKS
-- =========================================

SELECT
    COUNT(*) AS total_orders,
    
    COUNT(order_approved_at) AS approved_orders,
    
    COUNT(order_delivered_customer_date) AS delivered_orders,
    
    COUNT(order_delivered_carrier_date) AS carrier_delivered_orders

FROM raw.orders;

-- =========================================
-- ORDER STATUS DISTRIBUTION
-- =========================================

SELECT
    order_status,
    COUNT(*) AS total_orders
FROM raw.orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- =========================================
-- DELIVERY DELAY ANALYSIS
-- =========================================

SELECT
    order_id,
    
    order_purchase_timestamp,
    
    order_estimated_delivery_date,
    
    order_delivered_customer_date,
    
    order_delivered_customer_date
        - order_estimated_delivery_date
        AS delivery_delay

FROM raw.orders

WHERE order_delivered_customer_date IS NOT NULL

LIMIT 20;

-- =========================================
-- LATE DELIVERY KPI
-- =========================================

SELECT
    COUNT(*) AS total_delivered_orders,

    COUNT(
        CASE
            WHEN order_delivered_customer_date
                 > order_estimated_delivery_date
            THEN 1
        END
    ) AS late_deliveries,

    ROUND(
        100.0 *
        COUNT(
            CASE
                WHEN order_delivered_customer_date
                     > order_estimated_delivery_date
                THEN 1
            END
        ) / COUNT(*),
        2
    ) AS late_delivery_percentage

FROM raw.orders

WHERE order_delivered_customer_date IS NOT NULL;

-- =========================================
-- LATE DELIVERY KPI - DATE-BASED VALIDATION
-- =========================================

SELECT
    COUNT(*) AS total_delivered_orders,

    COUNT(
        CASE
            WHEN order_delivered_customer_date::DATE
                 > order_estimated_delivery_date::DATE
            THEN 1
        END
    ) AS late_deliveries,

    ROUND(
        100.0 *
        COUNT(
            CASE
                WHEN order_delivered_customer_date::DATE
                     > order_estimated_delivery_date::DATE
                THEN 1
            END
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_percentage

FROM raw.orders

WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL;

-- =========================================
-- DELIVERY STATUS CONSISTENCY CHECK
-- =========================================

SELECT
    COUNT(*) AS delivered_without_date
FROM raw.orders
WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NULL;

-- =========================================
-- DELIVERY DATE AND STATUS MISMATCH
-- =========================================

SELECT order_status,
	COUNT(*) as delivery_mismatch
FROM raw.orders
WHERE order_status <> 'delivered'
	AND order_delivered_customer_date IS NOT NULL
GROUP BY order_status;
   
-- =========================================
-- INVESTIGATION OF CANCELED DELIVERED ORDERS
-- =========================================

SELECT order_id,
	order_status,
	order_purchase_timestamp::DATE AS purchase_date, 
	order_approved_at::DATE AS approval_date,
	order_delivered_carrier_date::DATE AS carrier_date,
	order_delivered_customer_date::DATE AS delivery_date,
	order_estimated_delivery_date::DATE AS estimate_date
FROM raw.orders
WHERE order_status = 'canceled'
	AND order_delivered_customer_date IS NOT NULL;
   
SELECT order_id,
	order_status,
	order_purchase_timestamp::DATE AS purchase_date, 
	order_approved_at::DATE AS approval_date,
	order_delivered_carrier_date::DATE AS carrier_date,
	order_delivered_customer_date::DATE AS delivery_date,
	order_estimated_delivery_date::DATE AS estimate_date,
	order_delivered_customer_date::DATE - order_estimated_delivery_date::DATE AS delivery_delay_days
FROM raw.orders
WHERE order_status = 'canceled'
	AND order_delivered_customer_date IS NOT NULL;
   
-- ============================================
-- CHRONOLOGICAL INCONSISTENCIES
-- ============================================

-- Orders approved before purchase

-- Check for orders approved before purchase
-- Result: 0 chronological inconsistencies

SELECT COUNT(*) AS approval_anomalies
FROM raw.orders
WHERE order_purchase_timestamp > order_approved_at;

-- Check for carrier handover before order approval
-- Result: 1359 chronological anomalies

SELECT COUNT(*) AS carrier_approval_anomalies
FROM raw.orders
WHERE order_approved_at > order_delivered_carrier_date;

-- Check for customer delivery before carrier handover
-- Result: 23 chronological anomalies

SELECT COUNT(*) AS delivery_chronology_anomalies
FROM raw.orders
WHERE order_delivered_customer_date < order_delivered_carrier_date;

-- Check for customer delivery before purchase
-- Result: 0 chronological anomalies

SELECT COUNT(*) AS delivery_before_purchase_anomalies
FROM raw.orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- Check for estimated delivery date before purchase
-- Result: 0 chronological anomalies

SELECT COUNT(*) AS estimate_purchase_anomalies
FROM raw.orders
WHERE order_estimated_delivery_date::DATE < order_purchase_timestamp::DATE;
   
   -- Investigate approval and carrier timestamp discrepancies.
-- ASC: smallest discrepancies (seconds or minutes).
-- DESC: largest discrepancies (days or months).

SELECT order_id,
	order_status,
	order_approved_at AS approval_date,
	order_delivered_carrier_date AS carrier_date,
	order_approved_at - order_delivered_carrier_date AS approval_carrier_discrepancy
FROM raw.orders
WHERE order_approved_at > order_delivered_carrier_date
ORDER BY approval_carrier_discrepancy DESC
LIMIT 20;

-- Purpose: Analyze approval-carrier timestamp anomalies by order status.
-- Findings: 1,359 anomalous orders.
-- Delivered: 1,350.
-- Shipped: 9.
-- No canceled orders identified.

SELECT COUNT(*) AS total,
	order_status
FROM raw.orders
WHERE order_approved_at > order_delivered_carrier_date
GROUP BY order_status
ORDER BY total DESC;

-- Purpose: Analyze approval-carrier anomalies at the calendar-date level,
-- excluding discrepancies occurring within the same calendar day.
-- Findings: 680 anomalous orders.
-- Delivered: 674.
-- Shipped: 6.
-- No canceled orders identified.
-- Comparison: 679 of the original 1,359 timestamp anomalies
-- occurred within the same calendar day (49.96%).

SELECT COUNT(*) AS total,
	order_status
FROM raw.orders
WHERE order_approved_at::DATE > order_delivered_carrier_date::DATE
GROUP BY order_status
ORDER BY total DESC;

-- Temporal concentration of approval-to-carrier
-- timestamp anomalies by approval date

SELECT COUNT(*) AS total,
	order_approved_at::DATE AS order_approved
FROM raw.orders
WHERE order_approved_at > order_delivered_carrier_date
GROUP BY order_approved_at::DATE
ORDER BY total DESC
LIMIT 20;

-- Daily approval volume on dates with the highest
-- concentration of approval-to-carrier anomalies

SELECT COUNT(*) AS total,
	order_approved_at::DATE AS order_approved
FROM raw.orders
WHERE order_approved_at::DATE IN('2018-07-05','2018-04-24') 
GROUP BY order_approved_at::DATE
ORDER BY total DESC;

-- Quantification of daily approval-to-carrier timestamp
-- anomalies using conditional aggregation to assess
-- the prevalence of chronological inconsistencies
-- on critical approval dates.

SELECT COUNT(*) AS total,
	order_approved_at::DATE AS order_approved,
	SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) AS anomalous_orders,
	ROUND(
    SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) * 100.0 / COUNT(*),
    2
) AS anomaly_rate
FROM raw.orders
WHERE order_approved_at::DATE IN('2018-07-05','2018-04-24') 
GROUP BY order_approved_at::DATE
ORDER BY total DESC;

-- Daily Approval-to-Carrier Anomaly Rate Analysis
-- Minimum Daily Order Volume: 100 Orders
-- Timestamp-Level Chronological Validation

SELECT COUNT(*) AS total,
	order_approved_at::DATE AS order_approved,
	SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) AS anomalous_orders,
	ROUND(
    SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) * 100.0 / COUNT(*),
    2
) AS anomaly_rate
FROM raw.orders
WHERE order_approved_at IS NOT NULL
GROUP BY order_approved_at::DATE
HAVING COUNT(*) >= 100
ORDER BY anomaly_rate DESC
LIMIT 20;

-- Intraday Temporal Distribution of Approval-to-Carrier Anomalies
-- Hourly Aggregation of High-Anomaly Approval Dates
-- Investigation of Potential Batch Processing Patterns

SELECT COUNT(*) AS total,
       DATE_TRUNC('hour', order_approved_at) AS approval_hour,
	SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) AS anomalous_orders
FROM raw.orders
WHERE order_approved_at::DATE IN ('2018-07-05', '2018-04-24')
GROUP BY approval_hour
ORDER BY approval_hour ASC;

-- Minute-Level Temporal Analysis of Approval-Carrier Anomalies
-- Investigates the intra-hour concentration of chronological
-- inconsistencies during the peak anomaly period identified
-- on July 5, 2018, between 16:00 and 17:00.

SELECT COUNT(*) AS total,
       DATE_TRUNC('minute', order_approved_at) AS approval_minute,
	SUM(
    	CASE
       	 WHEN order_approved_at > order_delivered_carrier_date
       	 THEN 1
       	 ELSE 0
    END
) AS anomalous_orders
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
GROUP BY approval_minute
ORDER BY approval_minute ASC;

-- Daily approval timestamp anomaly rate
-- Minimum daily volume: 100 orders
-- Top 20 days ranked by anomaly rate

SELECT COUNT(*) AS total,
       order_approved_at::DATE AS order_approved,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders,
       ROUND(
           SUM(
               CASE
                   WHEN order_approved_at > order_delivered_carrier_date
                   THEN 1
                   ELSE 0
               END
           ) * 100.0 / COUNT(*), 2
       ) AS anomaly_rate
FROM raw.orders
WHERE order_approved_at IS NOT NULL
GROUP BY order_approved_at::DATE
HAVING COUNT(*) >= 100
ORDER BY anomaly_rate DESC
LIMIT 20;

-- Hourly distribution of approval anomalies
-- Selected dates: April 24 and July 5, 2018

SELECT COUNT(*) AS total,
       DATE_TRUNC('hour', order_approved_at) AS approval_hour,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders
FROM raw.orders
WHERE order_approved_at::DATE IN ('2018-07-05', '2018-04-24')
GROUP BY approval_hour
ORDER BY approval_hour ASC;

-- Minute-level distribution of approval anomalies
-- July 5, 2018, between 16:00 and 17:00

SELECT COUNT(*) AS total,
       DATE_TRUNC('minute', order_approved_at) AS approval_minute,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
GROUP BY approval_minute
ORDER BY approval_minute ASC;

-- Cross-analysis of purchase day and approval minute

SELECT COUNT(*) AS total,
       DATE_TRUNC('day', order_purchase_timestamp) AS purchase_day,
       DATE_TRUNC('minute', order_approved_at) AS approval_minute,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
GROUP BY purchase_day, approval_minute
ORDER BY purchase_day ASC, approval_minute ASC;

-- Approval anomaly rate by purchase day

SELECT COUNT(*) AS total,
       DATE_TRUNC('day', order_purchase_timestamp) AS purchase_day,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders,
       ROUND(
           SUM(
               CASE
                   WHEN order_approved_at > order_delivered_carrier_date
                   THEN 1
                   ELSE 0
               END
           ) * 100.0 / COUNT(*), 2
       ) AS anomaly_rate
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
GROUP BY purchase_day
ORDER BY purchase_day ASC;

-- Approval anomaly rate by carrier day

SELECT COUNT(*) AS total,
       DATE_TRUNC('day', order_delivered_carrier_date) AS carrier_day,
       SUM(
           CASE
               WHEN order_approved_at > order_delivered_carrier_date
               THEN 1
               ELSE 0
           END
       ) AS anomalous_orders,
       ROUND(
           SUM(
               CASE
                   WHEN order_approved_at > order_delivered_carrier_date
                   THEN 1
                   ELSE 0
               END
           ) * 100.0 / COUNT(*), 2
       ) AS anomaly_rate
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
GROUP BY carrier_day
ORDER BY carrier_day ASC;

-- Record-level analysis of same-day approval discrepancies

SELECT order_id,
       order_approved_at,
       order_delivered_carrier_date,
       order_approved_at - order_delivered_carrier_date AS approval_delay
FROM raw.orders
WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
  AND order_delivered_carrier_date >= '2018-07-05 00:00:00'
  AND order_delivered_carrier_date < '2018-07-06 00:00:00'
  AND order_approved_at > order_delivered_carrier_date
ORDER BY approval_delay DESC;

-- Statistical summary of same-day approval discrepancies
-- Approval window: July 5, 2018, 16:00-17:00

SELECT
    COUNT(*) AS total_anomalous_orders,
    MIN(order_approved_at - order_delivered_carrier_date) AS min_delay,
    MAX(order_approved_at - order_delivered_carrier_date) AS max_delay,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY order_approved_at - order_delivered_carrier_date
    ) AS median_delay,
    AVG(order_approved_at - order_delivered_carrier_date) AS avg_delay

FROM raw.orders

WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
  AND order_delivered_carrier_date >= '2018-07-05 00:00:00'
  AND order_delivered_carrier_date < '2018-07-06 00:00:00'
  AND order_approved_at > order_delivered_carrier_date;

-- Findings:
-- Total anomalous orders: 215
-- Minimum discrepancy: 00:13:15
-- Maximum discrepancy: 08:54:36
-- Median discrepancy: 02:15:07
-- Average discrepancy: approximately 02:54:51
-- Mean exceeds median by approximately 39 minutes and 44 seconds.

-- Frequency distribution of same-day approval discrepancies
-- Classification using CASE WHEN and INTERVAL
-- Dynamic percentage calculation using a window function

SELECT
    COUNT(*) AS total_anomalous_orders,

    CASE
        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '1 hour'
            THEN 'Less than 1 hour'

        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '2 hours'
            THEN '1 to less than 2 hours'

        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '4 hours'
            THEN '2 to less than 4 hours'

        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '6 hours'
            THEN '4 to less than 6 hours'

        ELSE '6 hours or more'
    END AS delay_category,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2
    ) AS percentage_of_anomalies

FROM raw.orders

WHERE order_approved_at >= '2018-07-05 16:00:00'
  AND order_approved_at < '2018-07-05 17:00:00'
  AND order_delivered_carrier_date >= '2018-07-05 00:00:00'
  AND order_delivered_carrier_date < '2018-07-06 00:00:00'
  AND order_approved_at > order_delivered_carrier_date

GROUP BY delay_category

ORDER BY MIN(
    order_approved_at - order_delivered_carrier_date
) ASC;

-- Findings:
-- Less than 1 hour: 21 orders (9.77%)
-- 1 to less than 2 hours: 62 orders (28.84%)
-- 2 to less than 4 hours: 80 orders (37.21%)
-- 4 to less than 6 hours: 36 orders (16.74%)
-- 6 hours or more: 16 orders (7.44%)
--
-- Validation: 215 orders, 100% of the selected population.
-- 90.23% of orders presented discrepancies of at least 1 hour.
-- Categories represent exploratory thresholds,
-- not established business performance standards.

-- Distribution of anomalous orders across sellers
-- Approval window: July 5, 2018, 16:00-17:00

SELECT oi.seller_id,
    COUNT(DISTINCT o.order_id) AS total_anomalous_orders

				
FROM raw.orders AS o
INNER JOIN raw.order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_approved_at >= '2018-07-05 16:00:00'
  AND o.order_approved_at < '2018-07-05 17:00:00'
    AND o.order_approved_at > o.order_delivered_carrier_date

GROUP BY oi.seller_id

ORDER BY total_anomalous_orders desc;

-- Validation of anomalous order retention after INNER JOIN

SELECT 
    COUNT(DISTINCT o.order_id) AS total_anomalous_orders

				
FROM raw.orders AS o
INNER JOIN raw.order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_approved_at >= '2018-07-05 16:00:00'
  AND o.order_approved_at < '2018-07-05 17:00:00'
    AND o.order_approved_at > o.order_delivered_carrier_date;

-- Seller-level anomaly rates within the selected approval window
-- Excludes orders with missing carrier timestamps

SELECT 
	oi.seller_id,
	
    COUNT(DISTINCT o.order_id) AS total_orders,
	
	COUNT(DISTINCT
    CASE
        WHEN o.order_approved_at > o.order_delivered_carrier_date
        THEN o.order_id
    END
) AS total_anomalous_orders,

ROUND(
    COUNT(DISTINCT
        CASE
            WHEN o.order_approved_at > o.order_delivered_carrier_date
            THEN o.order_id
        END
    ) * 100.0 / COUNT(DISTINCT o.order_id), 2
) AS anomaly_rate_seller
				
FROM raw.orders AS o
INNER JOIN raw.order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_approved_at >= '2018-07-05 16:00:00'
	AND o.order_approved_at < '2018-07-05 17:00:00'
	AND o.order_delivered_carrier_date IS NOT NULL

GROUP BY oi.seller_id
ORDER BY total_anomalous_orders DESC;

-- Refactored seller-level anomaly analysis using CTE
-- Separates aggregation from anomaly rate calculation
-- Improves readability and maintainability

WITH seller_metrics AS (
	SELECT oi.seller_id,
	
    COUNT(DISTINCT o.order_id) AS total_orders,
	
	COUNT(DISTINCT
    CASE
        WHEN o.order_approved_at > o.order_delivered_carrier_date
        THEN o.order_id
    END
) AS total_anomalous_orders

FROM raw.orders AS o
INNER JOIN raw.order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_approved_at >= '2018-07-05 16:00:00'
	AND o.order_approved_at < '2018-07-05 17:00:00'
	AND o.order_delivered_carrier_date IS NOT NULL

GROUP BY oi.seller_id)

SELECT
    seller_id,
    total_orders,
    total_anomalous_orders,
    ROUND(
        total_anomalous_orders * 100.0 / total_orders, 2
    ) AS anomaly_rate_seller

FROM seller_metrics

ORDER BY total_anomalous_orders DESC;

