.mode list
select id, timestamp, provider, model, promptTokens, completionTokens,
       json_extract(tokens,'$.cached_tokens') as cached,
       round(json_extract(tokens,'$.cached_tokens')*1.0/promptTokens,4) as ratio
  from usageHistory
 where provider like 'minimax-code%'
   and timestamp > datetime('now','-10 minutes')
 order by id desc limit 8;
