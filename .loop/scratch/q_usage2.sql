.mode line
select id, timestamp, provider, promptTokens, completionTokens, tokens
from usageHistory
where provider like 'minimax-code%'
order by id desc limit 2;
