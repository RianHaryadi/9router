.mode line
select '30d tokens per keyRef';
select apiKey, count(*) n, sum(promptTokens) pt, sum(completionTokens) ct
  from usageHistory where timestamp > datetime('now','-30 days') group by apiKey;
select 'projected monthly cost post-fix (pt * 0.26/1M + ct * 1.2/1M est)';
