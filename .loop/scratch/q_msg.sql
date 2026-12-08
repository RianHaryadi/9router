.mode line
select id, provider, model,
  json_type(json_extract(data,'$.request.messages')) as msgs_type,
  length(json_extract(data,'$.request.messages')) as msgs_len,
  substr(json_extract(data,'$.response.content'),1,100) as content
  from requestDetails
 where json_extract(data,'$.request.messages') is not null
 order by rowid desc limit 3;
