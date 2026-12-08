.mode line
select id, name, isActive, budgetLimitCents, budgetPeriod, budgetSpentCents, rpmLimit, tpmLimit from apiKeys;
select '---spend per keyRef last 7d---';
select apiKey, count(*) n, round(sum(cost),4) cost, sum(promptTokens) pt, sum(completionTokens) ct
  from usageHistory where timestamp > datetime('now','-7 days') group by apiKey;
select '---cost per day---';
select date(timestamp) d, count(*) n, round(sum(cost),4) cost from usageHistory
 where timestamp > datetime('now','-14 days') group by d order by d;
