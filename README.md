# Retail Sales Performance & Growth Driver Analysis

**Individual Portfolio Project | Python · SQL (DuckDB) · Power BI**

[Download Power BI Report (.pbix)](dashboard/RetailSales.pbix) | [Read Full Analysis Report (PDF)](reports/retail_sales_analysis.pdf)

## Business Case

Sales growth does not always reflect stronger purchasing activity. A retailer may generate higher sales despite receiving fewer orders, selling fewer units, or experiencing an increase in cancellations.

This project examines the sales performance of a UK-based online giftware retailer using over one million historical transaction records. The objective is to identify the drivers of sales growth, evaluate product and market performance, and recommend priorities for sustaining growth.

The analysis compares January–November 2011 with the same period in 2010. December is excluded from the year-over-year comparison because December 2011 contains incomplete data.

## Key Findings

| Metric | Jan–Nov 2011 | YoY Change |
|---|---:|---:|
| Gross Sales | £8.88M | +2.89% |
| Net Sales | £8.59M | +2.19% |
| Orders | 17,407 | −3.71% |
| Units Sold | 4.91M | −6.00% |
| Average Order Value | £510.03 | +6.85% |
| Cancellation Value Rate | 3.23% | +0.67 pp |

**Higher order value offset declining order volumes.**  
The reduction in orders contributed a negative £319.8K to Gross Sales growth, while higher average order value contributed £569.4K, resulting in an overall increase of £249.6K in Gross Sales.

**International markets drove nearly all Net Sales growth.**  
International Gross Sales increased by 13.04%, supported by a 22.77% increase in orders. Meanwhile, UK orders declined by 5.89%, and domestic Net Sales remained broadly flat.

**Increased cancellations weakened sales growth.**  
Cancellation Value increased by 29.62%, offsetting 26.3% of the increase in Gross Sales and reducing Net Sales growth to £184K.

**Gross Sales alone can misrepresent product performance.**  
The Medium Ceramic Top Storage Jar (23166) contributed £81.4K to Gross Sales growth but generated only £4.0K in additional Net Sales, with a Cancellation Value Rate of 95.13%.

## Power BI Dashboard

The interactive two-page report supports sales performance monitoring and diagnostic analysis across reporting periods, markets, countries and products.

### Sales Performance

An overview of key sales metrics, monthly performance, year-over-year changes and cancellation trends.

![Sales Performance Dashboard](dashboard/preview/sales_performance.png)

### Growth Drivers

A breakdown of sales growth by order volume, average order value, market, country and product, alongside product-level cancellation performance.

![Growth Drivers Dashboard](dashboard/preview/growth_drivers.png)

[Download the Power BI report (.pbix)](dashboard/RetailSales.pbix) and open it in Power BI Desktop to explore the interactive report, data model and DAX measures.

## Business Recommendations

| Priority | Recommended Action |
|---|---|
| Domestic sales performance | Investigate declining UK order volumes and assess opportunities to improve customer retention and purchasing activity. |
| Product assortment | Review availability and sales opportunities for Rabbit Night Light, Party Bunting and Spotty Bunting, which delivered positive Net Sales growth with relatively low cancellation rates. |
| Cancellation management | Prioritize the review of high-value cancellation transactions, particularly product 23166, and monitor Gross Sales and Net Sales together. |
| International growth | Assess the sustainability of growth in Australia and France while investigating declining sales in Ireland and Denmark. |

## Full Analysis Report

The full business report presents the analytical findings, supporting visualizations, product-level investigation and business recommendations.

[Read the full analysis report (PDF)](reports/retail_sales_analysis.pdf)

## Technical Approach

### Data Exploration and Preparation — Python

- Explored 1,067,371 transaction records from two worksheets.
- Identified and removed 22,523 confirmed overlapping records, retaining 1,044,848 transaction lines.
- Classified transactions into sales, cancellations, adjustments and unresolved entries.
- Preserved uncertain duplicates, missing customer identifiers and extreme transactions rather than applying blanket removal rules.
- Performed reconciliation and sensitivity checks to assess the robustness of analytical results.

### Business Analysis — SQL and Python

- Comparable-period KPI and monthly sales analysis.
- Order volume and average order value decomposition.
- Market, country and product contribution analysis.
- Product-level cancellation diagnostics and transaction investigation.

### Data Modeling and Visualization — Power BI

- Four-table star schema with transaction, date, product and market tables.
- DAX measures for sales KPIs, year-over-year comparisons and growth decomposition.
- Interactive report pages with synchronized filters.

Detailed metric definitions are available in the [KPI Dictionary](docs/kpi_dictionary.md).

## Repository Structure

```text
retail-sales-analytics/
├── dashboard/
│   ├── RetailSales.pbix
│   ├── preview/
│   │   ├── sales_performance.png
│   │   └── growth_drivers.png
│   └── themes/
│       └── CorporateNavy.json
├── data/
│   └── README.md
├── docs/
│   └── kpi_dictionary.md
├── notebooks/
│   ├── 01_eda.ipynb
│   ├── 02_data_preparation.ipynb
│   └── 03_diagnostic_analysis.ipynb
├── reports/
│   └── retail_sales_analysis.pdf
├── sql/
│   ├── sales_performance.sql
│   ├── growth_drivers.sql
│   └── cancellation_analysis.sql
├── .gitignore
├── requirements.txt
└── README.md
```

## Reproducing the Analysis

The project was developed using Python 3.11.9, DuckDB and Power BI Desktop.

**1. Set up the Python environment**

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

**2. Download and prepare the dataset**

Follow the [data preparation instructions](data/README.md). Raw and processed datasets are excluded from the repository.

**3. Run the notebooks in order**

- [Exploratory Data Analysis](notebooks/01_eda.ipynb)
- [Data Preparation](notebooks/02_data_preparation.ipynb)
- [Diagnostic Analysis](notebooks/03_diagnostic_analysis.ipynb)

Notebook outputs are retained for inspection without rerunning the analysis.

**4. Run the SQL queries**

Execute the scripts in `sql/` using DuckDB from the repository root.

**5. Open the Power BI report**

Open `dashboard/RetailSales.pbix` in Power BI Desktop. To refresh the report using locally prepared data, navigate to **Transform data → Manage Parameters**, set `RetailTransactionsPath` to the absolute path of the prepared Parquet file, and apply changes and refresh.

## Data Source and Limitations

**Dataset:** [Online Retail II — UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/502/online+retail+ii)

The dataset contains transactions from a UK-based non-store retailer between December 2009 and December 2011.

The analysis focuses on classified merchandise transactions. Gross Sales and Net Sales are operational metrics rather than audited accounting revenue. Growth decompositions quantify contributions, not causal relationships. Cancellation Value Rate measures monetary exposure rather than the proportion of orders cancelled or returned.

Costs, margins, inventory records and promotional data are unavailable. Business recommendations therefore identify priorities for further investigation rather than confirmed operational causes.

## Author

Bui Chau Anh
