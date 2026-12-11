# Data acquisition and preparation

Raw and processed data are kept locally and are not included in Git.

1. Download the original Excel workbook from the [UCI Online Retail II dataset page](https://archive.ics.uci.edu/dataset/502/online+retail+ii). Retain the source workbook and both worksheets unchanged. Review the dataset page for attribution and usage information.
2. Place it at `data/raw/online_retail_II.xlsx`, relative to the repository root. Create `data/raw/` if it is absent after cloning.
3. Select the Python environment installed from the unchanged root `requirements.txt`, then run `notebooks/01_eda.ipynb` followed by `notebooks/02_data_preparation.ipynb`.
4. Preparation writes `data/processed/retail_transactions.parquet`. The expected retained count is **1,044,848 transaction lines**, after removal of **22,523 confirmed worksheet-overlap records**. The notebook preserves lineage, classifications and row/value reconciliation checks. Do not apply additional cleaning before using the prepared file.
5. Run `notebooks/03_diagnostic_analysis.ipynb` for the existing diagnostics, or inspect its retained outputs. SQL scripts read the prepared file relative to the repository root.
6. Open [dashboard/RetailSales.pbix](../dashboard/RetailSales.pbix). Set the text parameter **RetailTransactionsPath** through **Transform data → Manage Parameters** to the full path of your prepared Parquet file, then apply and refresh. This one parameter supplies all four model tables.

The workbook covers December 2009–December 2011; December 2011 is partial. The default commercial comparison is January–November 2011 versus January–November 2010. Within-sheet duplicate candidates, missing customer identifiers and extreme transactions are retained under the documented preparation rules. Adjustments and unresolved transactions remain in the prepared file, separately classified.

The appended robustness cells preserve previously executed checks and saved console output. They were not rerun during release preparation. Their duplicate-removal scenario operates in memory and does not overwrite the prepared dataset.
