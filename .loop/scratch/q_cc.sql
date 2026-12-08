.mode line
select 'rows with cache_creation>0 (all providers, 30d)';
select count(*) n, sum(json_extract(tokens,'$.cache_creation_input_tokens')) total
  from usageHistory
 where json_extract(tokens,'$.cache_creation_input_tokens') > 0;
select 'by provider';
select provider, count(*) n, max(json_extract(tokens,'$.cache_creation_input_tokens')) mx
  from usageHistory
 where json_extract(tokens,'$.cache_creation_input_tokens') > 0
 group by provider;
select 'truncated request rows';
select count(*) from requestDetails where data like '%_truncated%';
select 'detail rows with messages';
select count(*) from requestDetails where json_extract(data,'$.request.messages') is not null;
