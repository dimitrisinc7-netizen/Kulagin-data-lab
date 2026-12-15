--Завдання 3. Матеріалізоване представлення
create materialized view source_stats_mv as
select source, count(*) as events_cnt 
from events_flat
group by source

explain analyze
select event_id, user_id, event_time, product_id
from events_flat
where user_id = 1234
order by event_time desc;
--Execution Time=9.751 ms

explain analyze
select source, events_cnt 
from source_stats_mv
--Execution Time=0.090 ms
-- до source_stats_mv запит виконався швидше

--Завдання 4. Застарілі дані
INSERT INTO site_events (event_id, user_id, event_type, event_time, product_id, properties)
VALUES (500001, 1234, 'page_view',   '2026-01-05 10:00', 15, '{"source": "tiktok", "campaign": "launch"}'),
       (500002, 1234, 'add_to_cart', '2026-01-05 10:02', 15, '{"source": "tiktok", "campaign": "launch"}'),
       (500003, 1234, 'checkout',    '2026-01-05 10:05', 15, '{"source": "tiktok", "campaign": "launch"}');

select source,  count(*) as events_cnt
from events_flat
where source = 'tiktok'
group by source
-- Є tiktok

select *
from source_stats_mv
where source = 'tiktok'
-- нема tiktok

refresh materialized view source_stats_mv
-- Є tiktok

--Завдання 5.1. Унікальний індекс
refresh materialized view concurrently source_stats_mv
--SQL Error [55000]: ERROR: cannot refresh materialized view "public.source_stats_mv" concurrently

create unique index source_stats_mv_key on source_stats_mv (source)

--Завдання 5.2. Нове джерело без зупинки дашборда
INSERT INTO site_events (event_id, user_id, event_type, event_time, product_id, properties)
VALUES (500004, 2001, 'page_view', '2026-01-06 18:30', 42, '{"source": "instagram", "campaign": "launch"}');

refresh materialized view concurrently source_stats_mv

select source, events_cnt
from source_stats_mv
group by source, events_cnt