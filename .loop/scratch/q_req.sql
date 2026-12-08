.mode line
select id,
  json_extract(data,'$.request') as req,
  json_type(json_extract(data,'$.request')) as req_type
  from requestDetails where data like '%MARKER-[REDACTED_PHONE]-XYZ%' order by rowid desc limit 1;
