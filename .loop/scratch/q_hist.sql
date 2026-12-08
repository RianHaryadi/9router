.mode list
select strftime('%Y-%m-%d %H:00',timestamp) as hr, count(*) n,
       round(avg(json_extract(tokens,'$.cached_tokens')*1.0/promptTokens),4) as ratio
  from usageHistory
 where provider like 'minimax-code%'
   and json_extract(tokens,'$.cached_tokens') is not null
 group by hr order by hr desc limit 12;
