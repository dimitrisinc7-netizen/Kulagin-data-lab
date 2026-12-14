-- Завдання 1. Історія дій користувача
explain analyze
select event_id, user_id, event_time, product_id
from site_events
where user_id = 1234
order by event_time desc
-- є Parallel Seq Scan

create index site_events_user_id_idx on site_events (user_id);
-- нема Parallel Seq Scan замість нього Bitmap Heap Scan on site_events

-- Завдання 2. Останні помилки оплати
explain analyze
select event_id, user_id, event_time
from site_events
where event_type = 'payment_failed'
order by event_time desc
limit 30;
-- є вузол Sort
create index site_events_type_time_idx on site_events (event_type, event_time);
-- нема вузла Sort

--Завдання 3. Події за один день

create index site_events_event_time_idx on site_events (event_time);

explain analyze
select event_id, user_id, event_type, event_time
from site_events
where date(event_time) = '2025-11-28'
-- 6 рядок стоїть фільтр
explain analyze
select event_id, user_id, event_type, event_time
from site_events
where event_time >= '2025-11-28' and event_time < '2025-11-29'
-- 1 рядок стоїть Index Cond

--Завдання 4. Компактний індекс на часі

create index site_events_event_time_brin on site_events USING brin (event_time);

select pg_size_pretty(pg_relation_size('site_events_event_time_brin')) as brin_size,
       pg_size_pretty(pg_relation_size('site_events_event_time_idx')) as btree_size;
--B-tree = 11MB чи BRIN = 24kB

--Завдання 5. Пошук за кампанією

explain analyze
select event_id, user_id, event_type, event_time
from site_events
where properties @> '{"campaign":"black_friday"}';

-- Є Parallel Seq Scan

create index site_events_properties_idx on site_events using gin (properties)

-- Нема Parallel Seq Scan