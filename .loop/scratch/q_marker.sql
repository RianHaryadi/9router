.mode line
select id, timestamp, provider, model,
  json_extract(data,'$.request._truncated') as trunc,
  json_extract(data,'$.request._originalSize') as size,
  json_extract(data,'$.response.content') as content,
  json_extract(data,'$.response.thinking') as thinking
  from requestDetails where data like '%MARKER-1795610853-XYZ%' order by rowid desc limit 3;
