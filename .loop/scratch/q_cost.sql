.mode line
select 'cost per 1M prompt tokens, by hour (keyRef 3666a260)';
select strftime('%Y-%m-%d %H', timestamp) hr, count(*) n,
       round(sum(cost),4) cost, sum(promptTokens) pt,
       round(sum(cost)/(sum(promptTokens)/1000000.0),4) usd_per_1m_pt
  from usageHistory
 where apiKey='3666a260ac7c943a' and timestamp >= '2026-11-25T00:00:00Z'
 group by hr order by hr;
