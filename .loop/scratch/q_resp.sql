.mode line
select 'empty-content rows';
select count(*) total,
       sum(case when json_extract(data,'$.response.content') like '[%' then 1 else 0 end) as empty_or_placeholder,
       sum(case when json_extract(data,'$.response.content') is not null and json_extract(data,'$.response.content') not like '[%' then 1 else 0 end) as has_content
  from requestDetails;
select 'sample non-empty content';
select substr(json_extract(data,'$.response.content'),1,120) from requestDetails
 where json_extract(data,'$.response.content') is not null and json_extract(data,'$.response.content') not like '[%' limit 3;
select 'thinking present';
select sum(case when json_extract(data,'$.response.thinking') is not null then 1 else 0 end) from requestDetails;
