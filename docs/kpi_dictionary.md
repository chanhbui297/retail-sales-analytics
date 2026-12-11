# KPI Dictionary

This document defines the business metrics, calculation rules and reporting conventions used in the Retail Sales Performance & Growth Driver Analysis project. It provides a consistent measurement reference across Python, SQL and Power BI.

## 1. Measurement Scope

| Attribute | Definition |
|---|---|
| Currency | GBP (£) |
| Data granularity | Invoice line |
| Order identifier | Distinct invoice identifier |
| Product identifier | StockCode |
| Geographic dimension | Country |
| Time dimension | InvoiceDate |
| Primary reporting frequency | Monthly |
| Baseline period | January–November 2010 |
| Current period | January–November 2011 |

The default comparison uses equivalent eleven-month periods because December 2011 contains incomplete data.

### Transaction Classification

| Transaction Type | Definition |
|---|---|
| `sale` | Eligible positive merchandise sales transaction |
| `cancellation` | Eligible merchandise transaction reversal |
| `adjustment` | Non-merchandise transaction or administrative adjustment |
| `unresolved` | Transaction requiring further investigation |

Transaction Value = Quantity × Unit Price

Eligible merchandise sales require positive quantity, positive unit price and a non-C-prefixed invoice. Eligible cancellations require negative quantity, positive unit price and a C-prefixed invoice.

Adjustments and unresolved transactions are retained in the prepared dataset but excluded from merchandise sales KPIs. Missing customer identifiers do not automatically disqualify otherwise eligible transactions.

Detailed classification rules are available in the [Data Preparation notebook](../notebooks/02_data_preparation.ipynb).

## 2. Core Sales KPIs

| KPI | Business Definition | Calculation | Unit |
|---|---|---|---|
| Gross Sales | Merchandise sales value before recorded cancellations | Sum of eligible sales transaction values | GBP |
| Cancellation Value | Monetary value of recorded merchandise reversals | Negative sum of eligible cancellation transaction values | GBP |
| Net Sales | Merchandise sales value after recorded cancellations | Gross Sales − Cancellation Value | GBP |
| Orders | Distinct invoices containing eligible sales transactions | Count distinct eligible sales invoices | Orders |
| Units Sold | Total quantity sold through eligible sales transactions | Sum of eligible sales quantities | Units |
| Average Order Value (AOV) | Average purchasing value per eligible invoice | Gross Sales / Orders | GBP/order |
| Units per Order (UPO) | Average purchasing quantity per eligible invoice | Units Sold / Orders | Units/order |
| Average Selling Price (ASP) | Quantity-weighted average recorded selling price | Gross Sales / Units Sold | GBP/unit |
| Cancellation Value Rate | Recorded cancellation value relative to Gross Sales | Cancellation Value / Gross Sales | % |

### Interpretation Notes

- Gross Sales and Net Sales are operational merchandise metrics, not audited accounting revenue.
- Orders measure distinct invoices, not unique customers.
- Product-filtered AOV measures the selected products' Gross Sales per qualifying invoice, rather than the full value of those invoices.
- ASP reflects both recorded selling prices and product mix.
- Units Sold may include different packaging sizes and does not represent standardized physical volume.
- Cancellation Value Rate is a monetary ratio, not the percentage of orders cancelled or a cohort-based return rate.
- Cancellation Value Rate may exceed 100% when recorded cancellations exceed Gross Sales within the selected reporting context.

## 3. Growth and Comparison Metrics

| Metric | Calculation | Unit |
|---|---|---|
| Gross Sales Change | Current Gross Sales − Prior-Year Gross Sales | GBP |
| Net Sales Change | Current Net Sales − Prior-Year Net Sales | GBP |
| Gross Sales YoY | Gross Sales Change / Prior-Year Gross Sales | % |
| Net Sales YoY | Net Sales Change / Prior-Year Net Sales | % |
| Orders YoY | (Current Orders − Prior-Year Orders) / Prior-Year Orders | % |
| Units Sold YoY | (Current Units Sold − Prior-Year Units Sold) / Prior-Year Units Sold | % |
| AOV YoY | (Current AOV − Prior-Year AOV) / Prior-Year AOV | % |
| ASP YoY | (Current ASP − Prior-Year ASP) / Prior-Year ASP | % |
| UPO YoY | (Current UPO − Prior-Year UPO) / Prior-Year UPO | % |
| Cancellation Value Rate Change | (Current Rate − Prior-Year Rate) × 100 | Percentage points |

### Comparison Rules

- Prior-year dates correspond to the selected reporting dates shifted back 12 months.
- Product and geographic filters remain active in prior-year calculations.
- Comparisons return BLANK when the required date ranges fall outside observed source coverage.
- Relative growth is undefined when the baseline value is zero.
- Growth rates with negative baseline values require cautious interpretation.
- Changes are calculated using unrounded values.

## 4. Contribution and Concentration Metrics

| Metric | Calculation | Business Purpose |
|---|---|---|
| Gross Sales Share | Group Gross Sales / Reference Total Gross Sales | Measure relative sales importance |
| Gross Sales Growth Contribution | Group Current Gross Sales − Group Prior-Year Gross Sales | Identify contributors to sales growth or decline |
| Cumulative Gross Sales Share | Cumulative Ranked Gross Sales / Total Gross Sales | Evaluate sales concentration |

Gross Sales Growth Contribution is expressed in GBP in the Power BI report. Positive and negative contributions reconcile to the aggregate Gross Sales change.

Gross Sales Share uses the selected reference population. The Power BI measure uses `ALLSELECTED` at the active grouping level while retaining date and other-dimension selections. Product scope takes precedence in product and market cross-tabs, while country shares retain the selected market-group context.

Cumulative Gross Sales Share is used in notebook-based Pareto analysis. Products are ranked by Gross Sales, with a deterministic secondary sorting key for ties. The 80% threshold is a descriptive reference rather than an assumed distribution.

## 5. Growth Decomposition

Growth decomposition quantifies the mathematical contributions of changes in sales drivers. It does not establish causal relationships.

### 5.1 Order Volume and AOV

Gross Sales = Orders × AOV

| Component | Formula |
|---|---|
| Orders Effect | (O₁ − O₀) × AOV₀ |
| AOV Effect | O₁ × (AOV₁ − AOV₀) |

Gross Sales Change = Orders Effect + AOV Effect

Where:

- O = Orders.
- AOV = Average Order Value.
- Subscript 0 = Baseline period.
- Subscript 1 = Current period.

The Orders Effect uses baseline AOV, while the AOV Effect uses current-period Orders. This sequential convention allocates the interaction between the two drivers to the AOV Effect.

Both periods must have valid order counts and AOV values for the decomposition to be interpreted.

### 5.2 Product Price and Volume

The diagnostic notebook extends growth analysis to product-level changes.

| Component | Formula |
|---|---|
| Product Volume Effect | (Q₁ − Q₀) × P₀ |
| Product Price Effect | (P₁ − P₀) × Q₁ |
| New-to-Period Effect | Current Gross Sales of products absent from baseline sales |
| Absent-from-Period Effect | Negative baseline Gross Sales of products absent from current sales |

Where Q represents Units Sold and P represents quantity-weighted ASP.

Price and volume effects are calculated for continuing products with eligible Gross Sales in both periods.

Gross Sales Change = Volume Effect + Price Effect + New-to-Period Effect + Absent-from-Period Effect

New-to-period and absent-from-period categories describe observed sales activity rather than confirmed product launches or discontinuations.

Product-level price effects should be interpreted with caution because consistent selling units cannot be verified.

### 5.3 Cancellation Impact

| Component | Formula |
|---|---|
| Cancellation Value Change | C₁ − C₀ |
| Cancellation Impact on Net Sales Change | −(C₁ − C₀) |

Where C represents Cancellation Value.

Net Sales Change = Gross Sales Change − Cancellation Value Change

This decomposition measures how changes in recorded cancellations affect the difference between Gross Sales growth and Net Sales growth in monetary terms.

## 6. Calculation and Aggregation Rules

### Aggregation

| Metric Type | Aggregation Rule |
|---|---|
| Gross Sales, Net Sales, Cancellation Value, Units Sold | Sum across non-overlapping transaction groups |
| Absolute Sales Change and Contribution | Sum across non-overlapping groups |
| Orders | Recalculate distinct invoice counts |
| AOV, UPO, ASP | Recalculate using aggregated components |
| Growth Rates, Sales Share, Cancellation Value Rate | Recalculate within the selected reporting context |

Distinct invoice counts must not be summed across overlapping product groups. Ratios must be calculated using aggregated numerators and denominators rather than averaging subgroup ratios.

### Zero and Undefined Values

- Gross Sales, Cancellation Value, Orders and Units Sold return zero for empty eligible sets.
- Ratios return BLANK or null when the denominator is zero.
- Unavailable prior-year comparisons remain BLANK.
- Cancellation values remain reportable even when Gross Sales is zero.
- Undefined ratios must not be silently replaced with zero.

### Presentation

| Metric Type | Format |
|---|---|
| Monetary values | GBP, with K or M abbreviations where appropriate |
| Orders and Units Sold | Whole numbers |
| AOV and ASP | GBP with two decimal places |
| Growth rates and shares | Percentage |
| Cancellation Value Rate Change | Percentage points |
| Undefined metrics | BLANK, null or N/A |

Calculations retain full numerical precision before display formatting.

## 7. Reconciliation and Validation

The following identities provide consistency checks across analytical outputs when the required denominators are valid:

- Gross Sales = Orders × AOV
- Units Sold = Orders × UPO
- Gross Sales = Units Sold × ASP
- AOV = UPO × ASP
- Net Sales = Gross Sales − Cancellation Value
- Gross Sales Change = Orders Effect + AOV Effect
- Net Sales Change = Gross Sales Change − Cancellation Value Change

Product and geographic contributions must reconcile to aggregate sales changes.

Transaction classification, distinct invoice counts, period coverage and cross-tool reconciliation are documented in the project notebooks. Monetary reconciliation uses a tolerance of £0.01.

See the [Diagnostic Analysis notebook](../notebooks/03_diagnostic_analysis.ipynb) for supporting calculations and sensitivity checks.

## 8. Power BI Measure Reference

The Power BI semantic model contains 35 measures, comprising 23 visible analytical measures and 12 hidden report-support measures.

The following table maps business terminology to the internal DAX measure names.

| Business Label | DAX Measure | Category |
|---|---|---|
| Gross Sales | `Positive Sales Value` | Sales Performance |
| Net Sales | `Net Recorded Sales Value` | Sales Performance |
| Orders | `Order Volume` | Sales Performance |
| Units Sold | `Units Sold` | Sales Performance |
| Cancellation Value | `Cancellation Value` | Cancellation |
| Cancellation Value Rate | `Cancellation Value Ratio` | Cancellation |
| Average Order Value | `AOV` | Sales Drivers |
| Average Selling Price | `ASP` | Sales Drivers |
| Units per Order | `Units per Order` | Sales Drivers |
| Gross Sales — Prior Year | `Positive Sales Value PY` | Prior Year |
| Net Sales — Prior Year | `Net Recorded Sales Value PY` | Prior Year |
| Orders — Prior Year | `Order Volume PY` | Prior Year |
| AOV — Prior Year | `AOV PY` | Prior Year |
| Gross Sales Change | `Positive Sales Change` | Growth |
| Net Sales Change | `Net Sales Change` | Growth |
| Gross Sales YoY | `YoY Sales Growth` | Growth |
| Net Sales YoY | `YoY Net Sales Growth` | Growth |
| Orders YoY | `YoY Order Growth` | Growth |
| AOV YoY | `YoY AOV Growth` | Growth |
| Orders Effect | `Order Volume Effect` | Decomposition |
| AOV Effect | `AOV Effect` | Decomposition |
| Gross Sales Share | `Sales Share` | Contribution |
| Gross Sales Growth Contribution | `Growth Contribution` | Contribution |

Hidden report-support measures provide additional prior-year comparisons, growth calculations, contribution rankings, comparison labels and conditional formatting.

The complete DAX implementation, data model and report configuration are available in [RetailSales.pbix](../dashboard/RetailSales.pbix).
