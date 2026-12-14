--Завдання 6.1. Таблиця за кварталами

create table events_by_quarter (
    event_id   bigint,
    user_id    integer   NOT NULL,
    event_type text      NOT NULL,
    event_time timestamp NOT NULL,
    product_id integer   NOT NULL,
    properties jsonb     NOT null,
    PRIMARY KEY (event_id, event_time)
) partition by range (event_time);

create table events_2025_q1 partition of events_by_quarter
       for values from ('2025-01-01') to ('2025-04-01');
create table events_2025_q2 partition of events_by_quarter
       for values from ('2025-04-01') to ('2025-07-01');
create table events_2025_q3 partition of events_by_quarter
       for values from ('2025-07-01') to ('2025-10-01');
create table events_2025_q4 partition of events_by_quarter
       for values from ('2025-10-01') to ('2026-01-01');
   
insert into events_by_quarter (event_id, user_id, event_type, event_time, product_id, properties)
select event_id, user_id, event_type, event_time, product_id, properties
from site_events

select tableoid::regclass::text as partition_name,
       COUNT(*) as events_cnt 
from events_by_quarter
group by partition_name
order by partition_name

--Завдання 6.2. Відсікання партицій

explain analyze
select event_type, count(*) as events_cnt
from events_by_quarter
where event_time >='2025-03-01' and event_time < '2025-04-01'
group by event_type
--Одна партиція events_2025_q1

explain analyze
select event_type, count(*) as events_cnt
from events_by_quarter
group by event_type
--4 Партиції
