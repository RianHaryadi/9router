.mode list
select provider, model, count(*) n,
  sum(case when json_extract(tokens,'$.cached_tokens')>0 then 1 else 0 end) with_cached,
  sum(case when json_extract(tokens,'$.cache_creation_input_tokens')>0 then 1 else 0 end) with_cc
  from usageHistory group by provider, model order by n desc limit 25;
