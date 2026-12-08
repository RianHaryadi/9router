.mode line
select id, model, provider,
  json_extract(data,'$.request._truncated') as trunc,
  json_extract(data,'$.request._originalSize') as size,
  json_extract(data,'$.response.content') as content,
  json_extract(data,'$.response.type') as rtype
  from requestDetails where data like '%OPENAI-1795611101-XYZ%' order by rowid desc limit 2;
