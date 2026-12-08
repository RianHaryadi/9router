.mode line
select 'post-fix hourly cost by keyRef';
select apiKey, strftime('%Y-%m-%d %H', timestamp) hr, count(*) n, round(sum(cost),4) cost,
       sum(promptTokens) pt
  from usageHistory
 where timestamp >= '2026-11-25T11:39:00Z'
 group by apiKey, hr order by hr desc limit 20;
select 'post-fix total';
select apiKey, count(*) n, round(sum(cost),4) cost, sum(promptTokens) pt
  from usageHistory where timestamp >= '2026-11-25T11:39:00Z' group by apiKey;
