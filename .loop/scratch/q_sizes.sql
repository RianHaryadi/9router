.mode list
select 'request body size distribution (bytes)';
select count(*) n,
       min(json_extract(data,'$.request._originalSize')) mn,
       max(json_extract(data,'$.request._originalSize')) mx,
       round(avg(json_extract(data,'$.request._originalSize'))) avg
  from requestDetails where json_extract(data,'$.request._originalSize') is not null;
select 'buckets';
select case
  when json_extract(data,'$.request._originalSize') < 262144 then 'a <256KB'
  when json_extract(data,'$.request._originalSize') < 524288 then 'b 256-512KB'
  when json_extract(data,'$.request._originalSize') < 1048576 then 'c 512KB-1MB'
  when json_extract(data,'$.request._originalSize') < 2097152 then 'd 1-2MB'
  else 'e >2MB' end bucket, count(*)
  from requestDetails where json_extract(data,'$.request._originalSize') is not null group by bucket;
select 'providerResponse size distribution';
select count(*) n, max(length(json_extract(data,'$.providerResponse'))) mx, round(avg(length(json_extract(data,'$.providerResponse')))) avg
  from requestDetails;
