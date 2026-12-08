.mode list
select 'where does the literal cache_creation appear in requestDetails?';
select
  sum(case when data like '%"request":%cache_creation%' then 1 else 0 end) as in_request,
  sum(case when data like '%"providerRequest":%cache_creation%' then 1 else 0 end) as in_providerRequest,
  sum(case when data like '%"providerResponse":%cache_creation%' then 1 else 0 end) as in_providerResponse,
  sum(case when data like '%"response":%cache_creation%' then 1 else 0 end) as in_response,
  sum(case when data like '%"tokens":%cache_creation%' then 1 else 0 end) as in_tokens,
  count(*) total
  from requestDetails;
