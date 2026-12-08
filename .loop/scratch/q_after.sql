.mode list
PRAGMA quick_check;
select 'settings', count(*) from settings;
select 'apiKeys', count(*) from apiKeys;
select 'schemaVersion', count(*) from schemaVersion;
select 'usageHistory', count(*) from usageHistory;
select 'fallbackEvents', count(*) from fallbackEvents;
