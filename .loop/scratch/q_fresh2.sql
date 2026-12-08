.mode list
select id, provider, model,
  json_extract(tokens,'$.prompt_tokens') pt,
  json_extract(tokens,'$.cached_tokens') cached,
  json_extract(tokens,'$.cache_creation_input_tokens') cc,
  json_extract(tokens,'$.prompt_tokens_details') ptd
  from usageHistory where id in (58057,58058,58059,58061);
