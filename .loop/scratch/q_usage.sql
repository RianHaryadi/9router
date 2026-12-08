.mode line
select id, timestamp, provider, model, promptTokens, completionTokens, substr(meta,1,400) as meta
from usageHistory
where provider like 'minimax-code%'
order by id desc limit 3;
