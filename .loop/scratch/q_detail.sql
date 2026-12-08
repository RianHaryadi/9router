.mode line
select 'post-fix rows detail';
select id, timestamp, model, promptTokens, completionTokens, cost,
       json_extract(tokens,'$.cached_tokens') cached,
       round(cost/(promptTokens/1000000.0),4) usd_per_1m_pt
  from usageHistory
 where apiKey='3666a260ac7c943a' and timestamp >= '2026-11-25T11:39:00Z'
 order by id desc limit 12;
