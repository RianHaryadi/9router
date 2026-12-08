.mode line
select id, model, provider,
  json_extract(data,'$.request.messages') as msgs,
  json_extract(data,'$.request.stream') as stream,
  json_extract(data,'$.response.type') as rtype,
  json_extract(data,'$.providerResponse') as provresp
  from requestDetails where data like '%MARKER-[REDACTED_PHONE]-XYZ%' order by rowid desc limit 1;
