--Завдання 1. Джерело трафіку як колонка
create view events_flat as 
select event_id, user_id, event_type, event_time, product_id, (properties ->> 'source') as source
from site_events

explain 
select count(*) as events_cnt, source
from events_flat
group by "source" 
order by events_cnt desc
--site_events

--Завдання 2. Події за днями
create view daily_events as 
select (event_time::date) as event_date, event_type, count(*) as events_cnt
from site_events
group by event_time::date, event_type 
order by event_time::date 

select event_date, event_type, events_cnt
from daily_events
where event_date >= '2025-11-28' and event_date < '2025-12-1'
group by event_date, event_type, events_cnt
order by event_date