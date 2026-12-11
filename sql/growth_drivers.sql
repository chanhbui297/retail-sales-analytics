-- Run from the repository root. All 2010/2011 results use January-November.
-- Existing sale classifications define positive sales; other categories are excluded.
CREATE OR REPLACE TEMP VIEW comparison_sales AS
SELECT
    year AS reporting_year,
    stock_code,
    product_display_name,
    country,
    market_group,
    invoice,
    quantity,
    transaction_value
FROM read_parquet('data/processed/retail_transactions.parquet')
WHERE transaction_type = 'sale'
  AND year IN (2010, 2011)
  AND month BETWEEN 1 AND 11;

-- Keep products sold in either period, using normalized codes and prepared display names.
CREATE OR REPLACE TEMP VIEW product_comparison AS
WITH product_totals AS (
    SELECT
        stock_code,
        product_display_name,
        SUM(CASE WHEN reporting_year = 2010 THEN transaction_value ELSE 0 END) AS sales_2010,
        SUM(CASE WHEN reporting_year = 2011 THEN transaction_value ELSE 0 END) AS sales_2011,
        SUM(CASE WHEN reporting_year = 2011 THEN quantity ELSE 0 END) AS units_2011
    FROM comparison_sales
    GROUP BY stock_code, product_display_name
)
SELECT
    *,
    sales_2011 - sales_2010 AS sales_change,
    CASE WHEN sales_2010 > 0 THEN
        100.0 * (sales_2011 - sales_2010) / NULLIF(sales_2010, 0)
    END AS growth_pct,
    CASE
        WHEN sales_2010 > 0 AND sales_2011 > 0 THEN 'continuing'
        WHEN sales_2010 = 0 AND sales_2011 > 0 THEN 'new-to-period'
        ELSE 'absent-from-period'
    END AS product_status
FROM product_totals;

-- 1a. Identify the 20 largest products by positive sales value in 2011.
SELECT stock_code, product_display_name, sales_2011, units_2011
FROM product_comparison
WHERE sales_2011 > 0
ORDER BY sales_2011 DESC, stock_code
LIMIT 20;

-- 1b. Identify the 20 largest products by units sold in 2011.
SELECT stock_code, product_display_name, units_2011, sales_2011
FROM product_comparison
WHERE sales_2011 > 0
ORDER BY units_2011 DESC, stock_code
LIMIT 20;

-- 2. Compare every product; new and absent mean presence within these windows only.
SELECT
    stock_code,
    product_display_name,
    sales_2010,
    sales_2011,
    sales_change,
    growth_pct,
    product_status
FROM product_comparison
ORDER BY sales_change DESC, stock_code;

-- Aggregate each country once, retaining countries present in either period.
CREATE OR REPLACE TEMP VIEW country_sales AS
SELECT
    country,
    SUM(CASE WHEN reporting_year = 2010 THEN transaction_value ELSE 0 END) AS sales_2010,
    SUM(CASE WHEN reporting_year = 2011 THEN transaction_value ELSE 0 END) AS sales_2011,
    COUNT(DISTINCT CASE WHEN reporting_year = 2011 THEN invoice END) AS orders_2011
FROM comparison_sales
GROUP BY country;

-- 3. Assess 2011 country importance and purchasing value, including zero-current-sales markets.
SELECT
    country,
    sales_2011,
    100.0 * sales_2011 / NULLIF((SELECT SUM(sales_2011) FROM country_sales), 0) AS sales_share_pct,
    orders_2011,
    sales_2011 / NULLIF(orders_2011, 0) AS aov_2011
FROM country_sales
ORDER BY sales_2011 DESC, country;

-- 4. Measure each country's GBP contribution; keep growth undefined without a positive baseline.
SELECT
    country,
    sales_2010,
    sales_2011,
    sales_2011 - sales_2010 AS absolute_growth_contribution,
    CASE WHEN sales_2010 > 0 THEN
        100.0 * (sales_2011 - sales_2010) / NULLIF(sales_2010, 0)
    END AS growth_pct
FROM country_sales
ORDER BY absolute_growth_contribution DESC, country;

-- 5. Compare UK and International performance; retain Unknown to reconcile all sales.
-- Order counts are calculated directly, rather than summed across countries.
WITH market_totals AS (
    SELECT
        market_group,
        SUM(CASE WHEN reporting_year = 2010 THEN transaction_value ELSE 0 END) AS sales_2010,
        SUM(CASE WHEN reporting_year = 2011 THEN transaction_value ELSE 0 END) AS sales_2011,
        COUNT(DISTINCT CASE WHEN reporting_year = 2010 THEN invoice END) AS orders_2010,
        COUNT(DISTINCT CASE WHEN reporting_year = 2011 THEN invoice END) AS orders_2011
    FROM comparison_sales
    GROUP BY market_group
)
SELECT
    market_group,
    sales_2010,
    sales_2011,
    sales_2011 - sales_2010 AS absolute_growth_contribution,
    CASE WHEN sales_2010 > 0 THEN
        100.0 * (sales_2011 - sales_2010) / NULLIF(sales_2010, 0)
    END AS growth_pct,
    100.0 * sales_2011 / NULLIF((SELECT SUM(sales_2011) FROM country_sales), 0) AS sales_share_2011_pct,
    orders_2010,
    orders_2011,
    sales_2010 / NULLIF(orders_2010, 0) AS aov_2010,
    sales_2011 / NULLIF(orders_2011, 0) AS aov_2011
FROM market_totals
ORDER BY sales_2011 DESC, market_group;
