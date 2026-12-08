--Завдання 1.1. Найбільші замовлення місяця

select order_id, created_at, total_amount, round((select avg(total_amount)
                                                  from shop.orders 
                                                  where country_code = 'PL'
                                                  and created_at between '2025-12-01' and '2026-01-01'), 2) as avg_amount
from shop.orders
where country_code = 'PL' 
and created_at between '2025-12-01' and '2026-01-01'
and total_amount > 5*(select avg(total_amount) 
                      from shop.orders 
                      where country_code = 'PL'
                      and created_at between '2025-12-01' and '2026-01-01')
order by total_amount desc, order_id;

--Задание 1.2. Повторные покупки за год

select country_code,
       count(customer_id) as customers_cnt, 
       count(orders_cnt) filter(where orders_cnt >= 2) as repeat_customers_cnt,
       round(avg(orders_cnt), 2) as avg_orders
from (select country_code, customer_id, count (order_id) as orders_cnt
      from shop.orders
      where created_at between '2025-12-01' and '2026-01-01'
      group by country_code, customer_id)
group by country_code;

--Завдання 1.3. Покупці з поверненими посилками 
      
select customer_id,
       first_name, 
       last_name, 
       phone
from shop.customers 
where customer_id in (select customer_id  
                      from shop.orders 
                      where status = 'returned_to_sender' 
                      and created_at between '2025-12-01' and '2026-01-01')
order by customer_id;

--Завдання 1.4. Товари, важчі за середній у своїй категорії

select p.product_id, 
       p.category_id,
       p.sku, 
       p.name, 
       p.weight_kg, 
       round((select avg(weight_kg)
              from shop.products
              where category_id = p.category_id), 3) as category_avg_weight
from shop.products p
where category_id in (8,9) and weight_kg > round((select avg(weight_kg)
                                                  from shop.products
                                                  where category_id = p.category_id), 3)
order by p.category_id, p.weight_kg desc, p.product_id;

--Завдання 1.5. Точки видачі без замовлень

select point_id, point_type, number, address
from shop.pickup_points
where city_id in (select city_id from shop.cities where name ='Ужгород') 
and point_id not in (select pickup_point_id 
                    from shop.orders 
                    where created_at between '2025-12-01' and '2026-01-01'
                    and pickup_point_id is not null)   
order by point_id;

--Завдання 1.6. Дні з продажами вище середнього

select d.order_date, d.orders_cnt, d.amount, round(a.avg_raw, 2) as avg_daily_amount
from (select created_at::date as order_date, count(*) as orders_cnt, sum(total_amount) as amount
      from shop.orders 
      where country_code = 'PL' 
      and created_at between '2025-12-01' and '2026-01-01'
      and status <> 'cancelled'
      group by created_at::date) d,
      (select avg(x.amount) as avg_raw
      from (select sum(total_amount) as amount
            from shop.orders
            where country_code = 'PL' 
            and created_at between '2025-12-01' and '2026-01-01'
            and status <> 'cancelled'
            group by created_at::date) x) a
where d.amount > a.avg_raw
order by d.order_date;

--Завдання 1.7. Товари в розділах каталогу

with recursive tree as (select c.category_id as section_id, c.name as section_name, c.category_id as category_id
from shop.categories c
join shop.categories par on par.category_id = c.parent_id
where par.parent_id is null 
union all
select t.category_id, t.section_name, ch.category_id
from tree t
join shop.categories ch on ch.parent_id = t.category_id)
select t.section_id, section_name, count(product_id) as products_cnt
from tree t
left join shop.products p on p.category_id = t.category_id
group by t.section_id, t.section_name
order by products_cnt desc, t.section_id;

