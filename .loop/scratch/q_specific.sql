.mode line
select id, timestamp, provider, model,
  json_extract(data,'$.requestId') as rid,
  json_extract(data,'$.tokens') as tokens,
  json_extract(data,'$.response.type') as rtype,
  length(json_extract(data,'$.response.content')) as content_len,
  length(json_extract(data,'$.response.thinking')) as think_len,
  json_extract(data,'$.request._truncated') as req_trunc,
  json_extract(data,'$.request._originalSize') as req_size
  from requestDetails where json_extract(data,'$.requestId') = 'mww3opa3-1rqdcrcb8';
