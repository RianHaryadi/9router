.mode line
select id, name, keyRef, budgetSpentCents from apiKeys;
select '--- 30d spend per keyRef';
select apiKey, count(*) n, round(sum(cost),2) cost from usageHistory
 where timestamp > datetime('now','-30 days') group by apiKey;
select '--- 30d spend per keyRef since budgetStartedAt-ish (month to date)';
select apiKey, count(*) n, round(sum(cost),2) cost from usageHistory
 where timestamp >= '2026-11-01' group by apiKey;
