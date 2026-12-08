.mode line
select id, timestamp, model, provider, tokens from usageHistory
 where timestamp > datetime('now','-3 minutes') order by id desc limit 5;
