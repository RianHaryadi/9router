.mode list
select 'total stored request bytes if untruncated (MB)';
select round(sum(json_extract(data,'$.request._originalSize'))/1048576.0,1) mb_total,
       round(sum(json_extract(data,'$.request._originalSize'))/1048576.0*1000/1000,1) mb_per_1k
  from requestDetails where json_extract(data,'$.request._originalSize') is not null;
select 'rows above each cap';
select
 sum(case when json_extract(data,'$.request._originalSize')<=262144 then 1 else 0 end) le_256k,
 sum(case when json_extract(data,'$.request._originalSize')<=524288 then 1 else 0 end) le_512k,
 sum(case when json_extract(data,'$.request._originalSize')<=1048576 then 1 else 0 end) le_1m,
 count(*) total
  from requestDetails where json_extract(data,'$.request._originalSize') is not null;
