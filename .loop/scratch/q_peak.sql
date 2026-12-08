.mode line
with m as (
  select apiKey, strftime('%Y-%m-%d %H:%M', timestamp) b, count(*) n,
         sum(promptTokens+completionTokens) t
    from usageHistory where timestamp > datetime('now','-30 days') group by apiKey, b
)
select apiKey, max(n) peak_rpm, max(t) peak_tpm from m group by apiKey;
