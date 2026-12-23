# Business analyst portfolio
**Sohan Pavan** · SQL, data quality, business requirements and process improvement

Five independent case studies. Each starts with a decision and ends with a recommendation. All findings describe historical data. No employer engagement or realised savings are claimed.

| Case | What I found | Decision |
|---|---|---|
| Review Five | Both rankings selected the same five repositories, covering 1,528 of 2,125 December issues without a first closure in 30 days. | Retain the simpler rule for further testing. |
| Tesco FY 2024/25 | Central Europe sales fell 3.0% at actual rates but rose 2.5% at constant rates. | Show both measures before revising targets. |
| UK account switching | Nationwide gained 4,569 more net switches than Barclays despite fewer incoming switches. | Investigate outflows before attributing performance to acquisition. |
| Repeat purchasing | 65.6% of identified buyers accounted for 93.1% of identified gross purchase value. | Test a second-order reminder against a holdout group. |
| Checkout quality | 132,220 eligible sales lines had no buyer ID. | Preserve guest sales and route unexplained gaps for review. |

## Explore
Download this repository as a ZIP, extract it and open **index.html** locally. Select a case for its chart and evidence. The fifth case includes proposed acceptance tests.

## Reproduce
Run the following from the extracted folder using DuckDB CLI.

```sh
duckdb -bail :memory: -c ".read Portfolio.sql"
```

[Analysis SQL](Portfolio.sql) uses bundled CSVs. [Source queries](Source_BigQuery.sql) are for provenance only and can consume substantial query quota.

## Evidence and limits
### 1. Review Five
[GH Archive · BigQuery](https://www.gharchive.org/)

I used September and October to rank projects with at least 50 openings. I left November out so even late October issues had 30 days of follow-up before the December decision. January completed the outcome window. One decision month cannot establish a year-round winner. GitHub issues are a proxy for support work.

### 2. Retail performance
[Tesco results · page 5](https://www.tescoplc.com/media/mxfjrk4x/tesco-plc-preliminary-results-2425-press-release.pdf#page=5)

I reconciled two segments to the group totals and compared growth on the same currency basis. The 5.5 percentage-point gap comes from subtracting −3.0% from +2.5%. Use published margins. Sales excluding fuel and VAT are not the denominator used for the published margin. ROI here means Republic of Ireland.

### 3. Bank switching
[Pay.UK · page 4](https://www.wearepay.uk/wp-content/uploads/2025/01/CASS-Dashboard-Q4-2024_V5.pdf#page=4)

I recalculated gains minus losses for ten selected brands. Barclays gained 7,493 more switches than Nationwide but lost 12,062 more. Those two differences explain the net ranking. Full CASS switches only. The source is the Q4 dashboard, which reports brand figures one quarter in arrears. Switches do not measure all account closures.

### 4. Repeat purchases
[D. Chen · UCI Online Retail](https://doi.org/10.24432/C5BW33)

I counted distinct invoices per customer after excluding cancellations, non-positive prices and quantities, and missing IDs. Counting product rows would wrongly classify multi-item orders as repeat purchases. Gross purchases exclude credits. Wholesalers and short observation windows can distort comparisons. No campaign was run.

### 5. Process improvement
[D. Chen · UCI Online Retail](https://doi.org/10.24432/C5BW33)

I mapped the observed reporting gap to three requirements and wrote acceptance tests. I would ask the checkout owner whether guest purchases are expected before setting any target. The proposed workflow is a design exercise. The dataset does not show why the IDs were absent. No change or saving is claimed.

## Input guide
- events.csv contains selected IssuesEvent fields for Sep 2025 to Jan 2026. months.csv covers Oct 2024 to Jan 2026, period YYMM. Matched all 100 overlapping repository-month counts and active-day counts before removing five identical duplicate label events. Counts cannot establish archive completeness. UTC. Pressure is the count with no first closure by day 30. Rank ties use intake then name. A closure exactly on day 30 counts as closed. Reopening does not reset first closure.
- tesco.csv contains two FY2024/25 reported segments. Growth rates are in percentage units. Verify 59,450 + 4,186 = 63,636 and 3,016 + 112 = 3,128. No currency attribution beyond the reported comparison.
- banks.csv contains ten selected UK brands for comparison, not market totals. No customer denominator is available.
- customers.csv and quality.csv are derived from Chen, D. (2015), Online Retail, UCI Machine Learning Repository, DOI 10.24432/C5BW33, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Dates 1 Dec 2010 through 9 Dec 2011. Customer keys were replaced with row numbers. Sales rounded to pence at line level. No invoice-level refunds netted. Cases 4 and 5 share this source.
- To regenerate customer aggregates, download [Online Retail](https://archive.ics.uci.edu/dataset/352/online+retail), unzip, then extract xl/sharedStrings.xml and xl/worksheets/sheet1.xml from the XLSX into raw/xl/... in this folder. Run `node prepare.cjs` with Node 24. The parser is specific to the supplied file layout.
- Case 5 is a proposed change. A checkout product owner would confirm guest rules and a data lead would own the exception queue. Test scenarios in the dashboard have not been deployed.


