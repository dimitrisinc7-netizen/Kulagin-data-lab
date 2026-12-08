--Завдання 2.1. Частка замовлення в денній виручці

select order_id, 
       created_at::date as order_date,
       total_amount, 
       sum(total_amount) over (partition by created_at::date) as day_amount, 
       round(100 * total_amount / sum(total_amount) over (partition by created_at::date), 2) as share_pct
from shop.orders
where country_code = 'PL'
and status <> 'canceled'
and created_at between '2025-12-01' and '2025-12-03' 
order by order_date, share_pct desc, order_id;

--Завдання 2.2. Виручка від початку місяця

select country_code,
       created_at::date as order_date,
       sum(total_amount) as amount,
       sum(sum(total_amount)) over (partition by country_code order by created_at::date) as running_amount
from shop.orders
where status <> 'cancelled'
and created_at between '2025-12-01' and '2026-01-01'
group by country_code, created_at::date
order by country_code, order_date;

--Завдання 2.3. Ковзне середнє за тиждень

select created_at::date as order_date,
       sum(total_amount) as amount, 
       round(avg(sum(total_amount)) over (order by created_at::date rows between 6 preceding and current row), 2) as avg_7d
from shop.orders
where status <> 'cancelled'
and country_code = 'PL'
and created_at between '2025-12-01' and '2026-01-01'
group by created_at::date
order by order_date;

--Завдання 2.4. Перша й остання ціна року

select pp.product_id, 
       pp.valid_from, 
       pp.price,
       first_value(pp.price) over(partition by pp.product_id order by pp.valid_from rows between unbounded preceding and unbounded following) as first_price, 
       last_value(pp.price) over(partition by pp.product_id order by pp.valid_from rows between unbounded preceding and unbounded following) as last_price
from shop.product_prices pp
join shop.products p on p.product_id = pp.product_id 
where p.category_id = 9
and pp.country_code = 'PL'
and pp.valid_from between '2025-01-01' and '2026-01-01'
and pp.price is not null
order by pp.product_id, pp.valid_from;

--Завдання 2.5. Рейтинг ноутбуків за вагою

select product_id, 
       name, 
       weight_kg, 
       rank() over(order by weight_kg) as weight_rank, 
       dense_rank() over(order by weight_kg) as weight_dense_rank
from shop.products
where category_id = 8
order by weight_kg, product_id;

--Завдання 2.6. Зміна виручки від місяця до місяця

select country_code, 
       date_trunc('month', created_at)::date as month,
       sum(total_amount) as amount, 
       lag (sum(total_amount)) over (partition by country_code order by date_trunc('month', created_at)::date) as prev_amount,
       round(100.0 * (sum(total_amount) - lag (sum(total_amount)) over (partition by country_code order by date_trunc('month', created_at)::date)) 
       / lag (sum(total_amount)) over (partition by country_code order by date_trunc('month', created_at)::date), 1) as change_pct
from shop.orders
where created_at between '2025-01-01' and '2026-01-01'
and status <> 'cancelled'
group by country_code, date_trunc('month', created_at)::date
order by country_code, month;

--Завдання 2.7. Три найпопулярніші товари кожної категорії

select category_id, 
       category_name, 
       place,
       product_id,
       product_name,
       units_sold
from (
       select c.category_id,
              c.name as category_name,
              row_number() over (partition by c.category_id order by sum(oi.quantity) desc, p.product_id) as place,
              p.product_id,
              p.name as product_name,
              sum(oi.quantity) as units_sold
       from shop.orders o
       join shop.order_items oi on oi.order_id = o.order_id
       join shop.products p on p.product_id = oi.product_id
       join shop.categories c on c.category_id = p.category_id
       where o.created_at between '2025-12-01' and '2026-01-01'
       and o.status <> 'cancelled' and o.country_code = 'UA'
       group by c.category_id, c.name, p.product_id, p.name
)
where place <= 3   
order by category_id, place;

--Завдання 2.8. Останній оплачений внесок розстрочки

select order_id, payment_id, installment_no, amount, created_at
from (select p.order_id, p.payment_id, p.installment_no, p.amount, p.created_at,
      row_number() over (partition by p.order_id order by p.created_at desc, p.payment_id desc) as rn
      from shop.orders o
      join shop.payments p on p.order_id = o.order_id
      where o.country_code = 'PL'
      and o.payment_method = 'installments'
      and o.created_at between '2025-10-01' and '2025-11-01'
      and p.payment_type = 'payment'
      and p.status = 'succeeded')
where rn = 1
order by order_id;

