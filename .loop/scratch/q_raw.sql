.mode line
select substr(json_extract(data,'$.providerResponse'),1,1500) from requestDetails
 where provider like 'minimax-code%' and data like '%cache_creation%'
 order by rowid desc limit 1;
