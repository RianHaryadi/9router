.mode line
select id, name, keyRef, budgetLimitCents, budgetPeriod, budgetStartedAt, budgetSpentCents, rpmLimit, tpmLimit from apiKeys;
select '--- counts before ---';
select 'settings', count(*) from settings;
select 'apiKeys', count(*) from apiKeys;
PRAGMA quick_check;
