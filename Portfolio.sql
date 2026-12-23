-- DuckDB. Execute from the folder containing the CSV files.
-- 01. Review Five: exact duplicate check and first-closure analysis
SET TimeZone='UTC';
CREATE OR REPLACE TABLE monthly AS SELECT * FROM read_csv_auto('months.csv');
CREATE OR REPLACE TABLE raw_events AS SELECT * FROM read_csv_auto('events.csv');
CREATE OR REPLACE TABLE events AS SELECT DISTINCT * FROM raw_events;
CREATE OR REPLACE VIEW discrepancies AS
WITH by_month AS (SELECT repo_name,strftime(created_at,'%y%m')::INT period,count(*) n,count(distinct created_at::date) days_seen FROM raw_events GROUP BY ALL)
SELECT * FROM (SELECT * FROM monthly WHERE period>=2509) m FULL JOIN by_month USING(repo_name,period)
WHERE issue_events IS DISTINCT FROM n OR days_seen IS DISTINCT FROM active_days;
SELECT CASE WHEN (SELECT count(*) FROM discrepancies)=0 AND (SELECT count(distinct (repo_name,period)) FROM monthly)=320
AND (SELECT count(*) FROM monthly)=320 AND (SELECT count(*) FROM raw_events)=87151
AND (SELECT count(*)=count(distinct event_id) AND count(*)=count(issue_number) AND count(*)=count(created_at) AND count(*)=count(action) FROM events)
THEN 'PASS' ELSE error('Inspect coverage and event IDs') END AS audit;
CREATE OR REPLACE TABLE life AS
SELECT repo_name,issue_number,min(created_at) filter(action='opened') op,min(created_at) filter(action='closed') cl,
countif(action='opened') opens FROM events GROUP BY 1,2;
CREATE OR REPLACE TABLE cohorts AS
SELECT repo_name,month(op) m,count(*) intake,
countif(cl IS NULL OR cl>op+interval 30 day) u,
countif(cl<=op+interval 7 day) early
FROM life WHERE opens=1 AND op<'2026-01-01' AND (cl IS NULL OR cl>=op) GROUP BY 1,2;
-- Freeze selection on 1 December. November never enters the ranking.
CREATE OR REPLACE TABLE scores AS
WITH h AS (SELECT repo_name,sum(intake) volume,sum(u) pressure FROM cohorts WHERE m IN(9,10) GROUP BY 1 HAVING sum(intake)>=50),
r AS (SELECT *, row_number() over(order by volume desc,repo_name) vr,
row_number() over(order by pressure desc,volume desc,repo_name) pr FROM h)
SELECT r.*,coalesce(c.intake,0) intake,coalesce(c.u,0) u,coalesce(c.early,0) early
FROM r LEFT JOIN cohorts c ON c.repo_name=r.repo_name AND c.m=12 ORDER BY pr;
CREATE OR REPLACE TABLE sensitivity AS
SELECT k,sum(u) filter(vr<=k) volume_total,sum(u) filter(pr<=k) pressure_total,
pressure_total-volume_total delta,countif(pr<=k and vr<=k) overlap FROM scores CROSS JOIN (values(3),(5),(7)) t(k) GROUP BY k ORDER BY k;

SELECT * FROM sensitivity;
SELECT repo_name, intake, u, vr, pr FROM scores WHERE pr<=5 ORDER BY pr;
SELECT sum(intake),sum(u),round(100*(SELECT sum(u) FROM scores WHERE pr<=5)/sum(u),1) coverage FROM cohorts WHERE m=12;

-- 02. Sales and profit (GBP millions). Reported margins use a different base.
SELECT segment, sales_constant_pct-sales_actual_pct AS currency_gap_pp,
round(100*sales_m/sum(sales_m) over(),1) AS sales_share_pct, reported_margin_pct FROM 'tesco.csv';
SELECT sum(sales_m) sales,sum(adjusted_profit_m) profit FROM 'tesco.csv';

-- 03. Full bank switches, July through September 2024
SELECT brand, gains-losses AS net_flow,rank() over(order by gains-losses desc) AS net_rank,
rank() over(order by gains desc) AS acquisition_rank FROM 'banks.csv' ORDER BY net_rank;
SELECT count(*) AS discrepancies FROM 'banks.csv' WHERE gains-losses<>published_net;

-- 04. Customer frequency and spend
SELECT orders>1 AS repeat_buyer,count(*) AS buyers,sum(orders) invoices,
sum(gross_pence)/100 gbp,round(100*sum(gross_pence)/sum(sum(gross_pence)) over(),1) share_pct
FROM 'customers.csv' GROUP BY 1;
SELECT CASE WHEN orders=1 THEN '1' WHEN orders<=4 THEN '2-4' ELSE '5+' END AS band,
count(*) buyers,round(avg(gross_pence)/100,2) avg_gbp FROM 'customers.csv' GROUP BY 1;

-- 05. Quality checks. Missing identifiers must not become one customer.
SELECT sum(lines) filter(stage IN ('Linked','Missing')) eligible,
round(100*sum(lines) filter(stage='Missing')/eligible,1) missing_pct,
sum(lines) filter(stage='All')-sum(lines) filter(stage<>'All') AS reconciliation_gap FROM 'quality.csv';
