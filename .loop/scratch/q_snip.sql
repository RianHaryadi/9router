.mode list
select 'providerResponse rows mentioning cache_creation + sample snippet';
select substr(json_extract(data,'$.providerResponse'), instr(json_extract(data,'$.providerResponse'),'cache_creation')-80, 220)
  from requestDetails
 where data like '%"providerResponse":%cache_creation%' and json_extract(data,'$.providerResponse') like '%cache_creation%'
 limit 2;
select 'providerRequest snippet';
select substr(json_extract(data,'$.providerRequest'), instr(json_extract(data,'$.providerRequest'),'cache_creation')-120, 260)
  from requestDetails
 where data like '%"providerRequest":%cache_creation%' and json_extract(data,'$.providerRequest') like '%cache_creation%'
 limit 2;
