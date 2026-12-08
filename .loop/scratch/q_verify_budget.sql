.mode line
select id, name, keyRef, budgetLimitCents, budgetPeriod, budgetStartedAt, budgetSpentCents, rpmLimit, tpmLimit from apiKeys;
PRAGMA quick_check;
