.mode list
select 'requestDetails rows';
select count(*), round(sum(length(data))/1048576.0,1) mb from requestDetails;
select 'growth per hour (rows)';
select strftime('%Y-%m-%d %H',timestamp) hr, count(*) n, round(sum(length(data))/1048576.0,2) mb
  from requestDetails group by hr order by hr desc limit 8;
select 'size per row avg';
select round(avg(length(data))) avg_bytes, max(length(data)) max_bytes from requestDetails;
