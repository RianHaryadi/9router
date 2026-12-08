.mode line
select id, timestamp, model, provider,
       json_extract(data,'$.request') as req,
       json_extract(data,'$.response') as resp
  from requestDetails
 where provider like 'minimax-code%' order by rowid desc limit 2;
