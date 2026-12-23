-- DuckDB CLI. Run in repository root. No remote queries.
SET TimeZone='UTC';
CREATE TEMP TABLE lines AS SELECT * FROM read_csv('retail_lines.csv.gz',types={'sku':'VARCHAR','hour':'INTEGER'});
CREATE TEMP TABLE baskets AS SELECT basket,min(day) AS dt,min(hour) AS hr,min(market) country,
 count(*) n,sum(pence) gross,count(distinct sku) width FROM lines GROUP BY basket;
SELECT CASE WHEN (SELECT count(*) FROM lines)=461385 AND (SELECT count(*) FROM baskets)=17407
AND NOT EXISTS (SELECT basket FROM lines GROUP BY basket HAVING count(DISTINCT (day,market))>1)
THEN 'PASS' ELSE error('Check basket keys') END AS data_check;

-- 06. How many SKUs account for 80% of gross value?
CREATE TEMP TABLE abc AS WITH s AS (SELECT sku,sum(pence) value_p,count(distinct basket) orders FROM lines GROUP BY 1),
ranked AS (SELECT *,coalesce(sum(value_p) over(order by value_p desc,sku rows between unbounded preceding and 1 preceding),0)/sum(value_p) over() prior_share FROM s)
SELECT *,case when prior_share<0.8 then 'A' when prior_share<0.95 then 'B' else 'C' end tier FROM ranked;
SELECT tier,count(*) skus,sum(value_p)/100 gbp,round(100*sum(value_p)/sum(sum(value_p)) over(),2) pct FROM abc GROUP BY 1 ORDER BY 1;
SELECT * FROM abc ORDER BY value_p DESC LIMIT 3;

-- One invoice spans 11:00 and 12:00 hours. Assign all its lines to the first recorded hour.
-- 07. When does order entry workload peak?
SELECT hr,count(*) orders,sum(n) line_count,round(avg(n),1) lines_per_order FROM baskets GROUP BY 1 ORDER BY 2 DESC LIMIT 6;
SELECT count(*) orders,sum(n) line_count FROM baskets WHERE hr BETWEEN 11 AND 13;

-- 08. Should international markets be ranked by frequency or value?
SELECT country,count(*) orders,sum(gross)/100 gbp,round(avg(gross)/100,2) mean_gbp,median(gross)/100 median_gbp FROM baskets WHERE country<>'United Kingdom' GROUP BY 1 HAVING count(*)>=50 ORDER BY gbp DESC LIMIT 6;

-- 09. Pair distinct SKUs, counting each invoice once per pair.
CREATE TEMP TABLE items AS SELECT DISTINCT basket,sku FROM lines;
CREATE TEMP TABLE pairs AS
WITH f AS (SELECT sku,count(*) n FROM items GROUP BY 1 HAVING count(*)>=200),
p AS (SELECT a.sku x,b.sku y,count(*) together FROM items a JOIN items b ON a.basket=b.basket AND a.sku<b.sku GROUP BY 1,2 HAVING count(*)>=100)
SELECT x,y,together,l.n nx,r.n ny,round(100*together/l.n,2) confidence_pct,
round(together*(SELECT count(*) FROM baskets)/(l.n*r.n),2) lift FROM p JOIN f l ON x=l.sku JOIN f r ON y=r.sku;
SELECT * FROM pairs ORDER BY together DESC,x,y LIMIT 4;

-- 10. Track first observed closures and subsequent reopenings for seven days.
CREATE TEMP TABLE ev AS SELECT DISTINCT * FROM 'events.csv';
CREATE TEMP TABLE followup AS
WITH first_close AS (SELECT repo_name,issue_number,min(created_at) closed FROM ev WHERE action='closed' GROUP BY 1,2)
SELECT f.repo_name,f.issue_number,f.closed,min(e.created_at) reopened FROM first_close f LEFT JOIN ev e
ON f.repo_name=e.repo_name AND f.issue_number=e.issue_number AND e.action='reopened'
AND e.created_at>f.closed AND e.created_at<=f.closed+interval 7 day
WHERE f.closed<'2026-01-25' GROUP BY 1,2,3;
SELECT count(*) observed,count(reopened) within_week,countif(reopened<=closed+interval 24 hour) within_day FROM followup;
SELECT strftime(closed,'%Y-%m') AS period,count(*) observed,count(reopened) reopened7,round(100*count(reopened)/count(*),2) pct FROM followup GROUP BY 1 ORDER BY 1;