-- Run from the repository root. Views exist only for this DuckDB session.
CREATE OR REPLACE TEMP VIEW retail_transactions AS
SELECT *
FROM read_parquet('data/processed/retail_transactions.parquet');

-- 1. Overall sales KPIs and reconciliation.
WITH totals AS (
    SELECT
        COUNT(*) AS transaction_rows,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        -SUM(CASE WHEN transaction_type = 'cancellation' THEN transaction_value ELSE 0 END) AS cancellation_value,
        COUNT(DISTINCT CASE WHEN transaction_type = 'sale' THEN invoice END) AS order_volume,
        SUM(CASE WHEN transaction_type = 'sale' THEN quantity ELSE 0 END) AS units_sold,
        SUM(CASE WHEN transaction_type = 'adjustment' THEN transaction_value ELSE 0 END) AS adjustment_value,
        SUM(CASE WHEN transaction_type = 'unresolved' THEN transaction_value ELSE 0 END) AS unresolved_value,
        SUM(transaction_value) AS all_transaction_value
    FROM retail_transactions
)
SELECT
    transaction_rows,
    positive_sales_value,
    cancellation_value,
    positive_sales_value - cancellation_value AS net_recorded_sales_value,
    order_volume,
    units_sold,
    positive_sales_value / NULLIF(order_volume, 0) AS aov,
    units_sold / NULLIF(order_volume, 0) AS units_per_order,
    positive_sales_value / NULLIF(units_sold, 0) AS asp,
    cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio,
    adjustment_value,
    unresolved_value,
    all_transaction_value
FROM totals;

-- Monthly totals used in queries 2 and 4.
CREATE OR REPLACE TEMP VIEW monthly_sales AS
WITH monthly_totals AS (
    SELECT
        DATE_TRUNC('month', transaction_date)::DATE AS month_start,
        MIN(transaction_date)::DATE AS first_transaction_date,
        MAX(transaction_date)::DATE AS last_transaction_date,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        -SUM(CASE WHEN transaction_type = 'cancellation' THEN transaction_value ELSE 0 END) AS cancellation_value,
        COUNT(DISTINCT CASE WHEN transaction_type = 'sale' THEN invoice END) AS order_volume,
        SUM(CASE WHEN transaction_type = 'sale' THEN quantity ELSE 0 END) AS units_sold
    FROM retail_transactions
    GROUP BY month_start
)
SELECT
    *,
    positive_sales_value - cancellation_value AS net_recorded_sales_value,
    positive_sales_value / NULLIF(order_volume, 0) AS aov,
    units_sold / NULLIF(order_volume, 0) AS units_per_order,
    positive_sales_value / NULLIF(units_sold, 0) AS asp,
    cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
FROM monthly_totals;

-- 2. Track monthly activity, including the partial December 2011 period.
SELECT
    month_start,
    positive_sales_value,
    cancellation_value,
    net_recorded_sales_value,
    order_volume,
    units_sold,
    aov,
    units_per_order,
    asp,
    cancellation_value_ratio,
    first_transaction_date,
    last_transaction_date
FROM monthly_sales
ORDER BY month_start;

-- 3. Compare January-November 2010 and 2011.
-- Cancellation ratio is a fraction; multiply its absolute change by 100 for percentage points.
WITH period_totals AS (
    SELECT
        EXTRACT(YEAR FROM transaction_date) AS reporting_year,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        -SUM(CASE WHEN transaction_type = 'cancellation' THEN transaction_value ELSE 0 END) AS cancellation_value,
        COUNT(DISTINCT CASE WHEN transaction_type = 'sale' THEN invoice END) AS order_volume,
        SUM(CASE WHEN transaction_type = 'sale' THEN quantity ELSE 0 END) AS units_sold
    FROM retail_transactions
    WHERE (transaction_date >= DATE '2010-01-01' AND transaction_date < DATE '2010-12-01')
       OR (transaction_date >= DATE '2011-01-01' AND transaction_date < DATE '2011-12-01')
    GROUP BY reporting_year
),
period_kpis AS (
    SELECT
        *,
        positive_sales_value - cancellation_value AS net_recorded_sales_value,
        positive_sales_value / NULLIF(order_volume, 0) AS aov,
        units_sold / NULLIF(order_volume, 0) AS units_per_order,
        positive_sales_value / NULLIF(units_sold, 0) AS asp,
        cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
    FROM period_totals
)
SELECT CAST(reporting_year AS VARCHAR) AS period,
    positive_sales_value,
    cancellation_value,
    net_recorded_sales_value,
    order_volume,
    units_sold,
    aov,
    units_per_order,
    asp,
    cancellation_value_ratio
FROM period_kpis
UNION ALL
SELECT 'Absolute change',
    c.positive_sales_value - b.positive_sales_value,
    c.cancellation_value - b.cancellation_value,
    c.net_recorded_sales_value - b.net_recorded_sales_value,
    c.order_volume - b.order_volume,
    c.units_sold - b.units_sold,
    c.aov - b.aov,
    c.units_per_order - b.units_per_order,
    c.asp - b.asp,
    c.cancellation_value_ratio - b.cancellation_value_ratio
FROM period_kpis b JOIN period_kpis c ON b.reporting_year = 2010 AND c.reporting_year = 2011
UNION ALL
SELECT 'Change (%)',
    CASE WHEN b.positive_sales_value > 0 THEN 100.0 * (c.positive_sales_value - b.positive_sales_value) / NULLIF(b.positive_sales_value, 0) END,
    CASE WHEN b.cancellation_value > 0 THEN 100.0 * (c.cancellation_value - b.cancellation_value) / NULLIF(b.cancellation_value, 0) END,
    CASE WHEN b.net_recorded_sales_value > 0 THEN 100.0 * (c.net_recorded_sales_value - b.net_recorded_sales_value) / NULLIF(b.net_recorded_sales_value, 0) END,
    CASE WHEN b.order_volume > 0 THEN 100.0 * (c.order_volume - b.order_volume) / NULLIF(b.order_volume, 0) END,
    CASE WHEN b.units_sold > 0 THEN 100.0 * (c.units_sold - b.units_sold) / NULLIF(b.units_sold, 0) END,
    CASE WHEN b.aov > 0 THEN 100.0 * (c.aov - b.aov) / NULLIF(b.aov, 0) END,
    CASE WHEN b.units_per_order > 0 THEN 100.0 * (c.units_per_order - b.units_per_order) / NULLIF(b.units_per_order, 0) END,
    CASE WHEN b.asp > 0 THEN 100.0 * (c.asp - b.asp) / NULLIF(b.asp, 0) END,
    CASE WHEN b.cancellation_value_ratio > 0 THEN 100.0 * (c.cancellation_value_ratio - b.cancellation_value_ratio) / NULLIF(b.cancellation_value_ratio, 0) END
FROM period_kpis b JOIN period_kpis c ON b.reporting_year = 2010 AND c.reporting_year = 2011;

-- 4. Sort months by their contribution to sales growth.
WITH monthly_changes AS (
    SELECT
        current_period.month_start,
        baseline.positive_sales_value AS positive_sales_2010,
        current_period.positive_sales_value AS positive_sales_2011,
        current_period.positive_sales_value - baseline.positive_sales_value AS positive_sales_change,
        100.0 * (current_period.positive_sales_value - baseline.positive_sales_value)
            / NULLIF(baseline.positive_sales_value, 0) AS positive_sales_yoy_pct,
        current_period.cancellation_value - baseline.cancellation_value AS cancellation_value_change,
        current_period.net_recorded_sales_value - baseline.net_recorded_sales_value AS net_sales_change,
        CASE WHEN baseline.net_recorded_sales_value > 0 THEN
            100.0 * (current_period.net_recorded_sales_value - baseline.net_recorded_sales_value)
            / NULLIF(baseline.net_recorded_sales_value, 0)
        END AS net_sales_yoy_pct
    FROM monthly_sales AS current_period
    JOIN monthly_sales AS baseline
        ON MONTH(current_period.month_start) = MONTH(baseline.month_start)
        AND YEAR(baseline.month_start) = 2010
    WHERE current_period.month_start >= DATE '2011-01-01'
      AND current_period.month_start < DATE '2011-12-01'
)
SELECT *
FROM monthly_changes
ORDER BY positive_sales_change DESC, month_start;
