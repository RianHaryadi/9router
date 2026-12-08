.mode line
select 'peak rpm per keyRef (last 7d, minute buckets)';
with m as (
  select apiKey, strftime('%Y-%m-%d %H:%M', timestamp) b from usageHistory
   where timestamp > datetime('now','-7 days')
)
select apiKey, count(*) from m group by apiKey, b order by count(*) desc limit 10;
select '--- tpm peak (per keyRef, per minute)';
with m as (
  select apiKey, strftime('%Y-%m-%d %H:%M', timestamp) b, sum(promptTokens+completionTokens) t
    from usageHistory where timestamp > datetime('now','-7 days') group by apiKey, b
)
select apiKey, max(t) from m group by apiKey;
