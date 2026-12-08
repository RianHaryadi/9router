.mode line
select id, timestamp, model, provider, tokens from usageHistory
 where provider like 'minimax-code%' order by id desc limit 2;
