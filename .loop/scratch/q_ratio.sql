.mode list
select 'after', count(*), round(avg(json_extract(tokens,'$.cached_tokens')*1.0/promptTokens),4) from usageHistory
 where provider like 'minimax-code%' and timestamp > '2026-11-25T11:39:00Z';
select 'before', count(*), round(avg(json_extract(tokens,'$.cached_tokens')*1.0/promptTokens),4) from usageHistory
 where provider like 'minimax-code%' and timestamp between '2026-11-25T10:00:00Z' and '2026-11-25T11:39:00Z';
