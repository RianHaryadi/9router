.mode line
select 'providerResponse contains cache_creation?';
select count(*) from requestDetails where data like '%cache_creation%';
select 'raw usage frames captured anywhere with cache_creation_input_tokens>0';
select count(*) from requestDetails where json_extract(data,'$.tokens.cache_creation_input_tokens') > 0;
select 'tokens rows where cached < prompt (uncached share)';
select id, model, provider,
  json_extract(tokens,'$.prompt_tokens') pt,
  json_extract(tokens,'$.cached_tokens') cached,
  json_extract(tokens,'$.prompt_tokens')-json_extract(tokens,'$.cached_tokens') uncached
  from usageHistory where provider like 'minimax-code%' order by id desc limit 5;
