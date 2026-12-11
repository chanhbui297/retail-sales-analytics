-- Run from the repository root. Keep the prepared classifications unchanged.
-- Cancellation value is a positive magnitude, not a cohort-based return rate.
CREATE OR REPLACE TEMP VIEW merchandise_transactions AS
SELECT
    transaction_date,
    invoice_timestamp,
    invoice,
    stock_code,
    product_display_name,
    country,
    quantity,
    price,
    transaction_type,
    transaction_value
FROM read_parquet('data/processed/retail_transactions.parquet')
WHERE transaction_type IN ('sale', 'cancellation');

-- 1. Track recorded reversals across the full history, including partial December 2011.
WITH monthly_totals AS (
    SELECT
        DATE_TRUNC('month', transaction_date)::DATE AS month_start,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        SUM(CASE WHEN transaction_type = 'cancellation' THEN -transaction_value ELSE 0 END) AS cancellation_value
    FROM merchandise_transactions
    GROUP BY month_start
)
SELECT
    month_start,
    positive_sales_value,
    cancellation_value,
    cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
FROM monthly_totals
ORDER BY month_start;

CREATE OR REPLACE TEMP VIEW current_period_transactions AS
SELECT *
FROM merchandise_transactions
WHERE transaction_date >= DATE '2011-01-01'
  AND transaction_date < DATE '2011-12-01';

-- 2. Compare product cancellation amounts and ratios without dropping cancellation-only codes.
WITH product_totals AS (
    SELECT
        stock_code,
        product_display_name,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        SUM(CASE WHEN transaction_type = 'cancellation' THEN -transaction_value ELSE 0 END) AS cancellation_value
    FROM current_period_transactions
    GROUP BY stock_code, product_display_name
)
SELECT
    stock_code,
    product_display_name,
    positive_sales_value,
    cancellation_value,
    cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
FROM product_totals
ORDER BY cancellation_value DESC, stock_code;

-- Inspect the largest January lines for 23166 to explain its cancellation exposure.
SELECT
    invoice,
    invoice_timestamp,
    stock_code,
    product_display_name,
    transaction_type,
    quantity,
    price,
    transaction_value
FROM current_period_transactions
WHERE stock_code = '23166'
  AND transaction_date < DATE '2011-02-01'
ORDER BY ABS(transaction_value) DESC, invoice
LIMIT 5;

-- 3. Show country cancellation exposure with the same sales denominator and period.
WITH country_totals AS (
    SELECT
        country,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        SUM(CASE WHEN transaction_type = 'cancellation' THEN -transaction_value ELSE 0 END) AS cancellation_value
    FROM current_period_transactions
    GROUP BY country
)
SELECT
    country,
    positive_sales_value,
    cancellation_value,
    cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
FROM country_totals
ORDER BY cancellation_value DESC, country;

-- 4. Separate the cancellation change from the positive sales change in net sales growth.
WITH period_totals AS (
    SELECT
        YEAR(transaction_date) AS reporting_year,
        SUM(CASE WHEN transaction_type = 'sale' THEN transaction_value ELSE 0 END) AS positive_sales_value,
        SUM(CASE WHEN transaction_type = 'cancellation' THEN -transaction_value ELSE 0 END) AS cancellation_value
    FROM merchandise_transactions
    WHERE YEAR(transaction_date) IN (2010, 2011)
      AND MONTH(transaction_date) BETWEEN 1 AND 11
    GROUP BY reporting_year
),
period_kpis AS (
    SELECT
        *,
        positive_sales_value - cancellation_value AS net_recorded_sales_value,
        cancellation_value / NULLIF(positive_sales_value, 0) AS cancellation_value_ratio
    FROM period_totals
)
SELECT
    baseline.positive_sales_value AS positive_sales_2010,
    current_period.positive_sales_value AS positive_sales_2011,
    baseline.cancellation_value AS cancellations_2010,
    current_period.cancellation_value AS cancellations_2011,
    baseline.net_recorded_sales_value AS net_sales_2010,
    current_period.net_recorded_sales_value AS net_sales_2011,
    baseline.cancellation_value_ratio AS cancellation_ratio_2010,
    current_period.cancellation_value_ratio AS cancellation_ratio_2011,
    current_period.positive_sales_value - baseline.positive_sales_value AS positive_sales_change,
    current_period.cancellation_value - baseline.cancellation_value AS cancellation_value_change,
    -(current_period.cancellation_value - baseline.cancellation_value) AS cancellation_impact_gbp,
    current_period.net_recorded_sales_value - baseline.net_recorded_sales_value AS net_sales_change,
    CASE WHEN baseline.cancellation_value > 0 THEN
        100.0 * (current_period.cancellation_value - baseline.cancellation_value)
        / NULLIF(baseline.cancellation_value, 0)
    END AS cancellation_growth_pct,
    CASE WHEN baseline.net_recorded_sales_value > 0 THEN
        100.0 * (current_period.net_recorded_sales_value - baseline.net_recorded_sales_value)
        / NULLIF(baseline.net_recorded_sales_value, 0)
    END AS net_sales_growth_pct,
    -- Use baseline net sales so this impact has the same denominator as net sales growth.
    CASE WHEN baseline.net_recorded_sales_value > 0 THEN
        -100.0 * (current_period.cancellation_value - baseline.cancellation_value)
        / NULLIF(baseline.net_recorded_sales_value, 0)
    END AS cancellation_impact_on_net_growth_pp
FROM period_kpis AS baseline
JOIN period_kpis AS current_period
    ON baseline.reporting_year = 2010 AND current_period.reporting_year = 2011;
