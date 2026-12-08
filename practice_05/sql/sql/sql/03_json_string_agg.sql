Завдання 3.1. Характеристики ноутбуків

select product_id,
       name,
       coalesce (attributes ->> 'chip', attributes ->> 'cpu') as processor,
       (attributes ->> 'ram_gb')::int as ram_gb,
       (attributes ->> 'storage_gb')::int as storage_gb,
       (attributes ->> 'screen_in')::float as screen_in
from shop.products
where category_id = 8
order by ram_gb desc, storage_gb desc, screen_in;

--Завдання 3.2. Великі планшети

select product_id, 
       name,
       attributes ->> 'chip' as chip,
       (attributes ->> 'screen_in')::float as screen_in, 
       (attributes ->> 'storage_gb')::int as storage_gb
from shop.products
where category_id = 9 
and (attributes ->> 'screen_in')::float >= '11'
and (attributes ->> 'storage_gb')::int >= '256'
order by screen_in desc, storage_gb desc, product_id;

--Завдання 3.3. Годинники з мобільним звʼязком

select product_id,
       name,
       attributes ->> 'color' as color
from shop.products
where category_id = 4
and (attributes @> '{"lte":true }' or attributes @> '{"cellular":true}')
order by product_id;

--Завдання 3.4. Картки зовнішніх SSD для партнера

select product_id,
       jsonb_build_object
       ('sku', p.sku, 'name', p.name, 'brand', b.name, 
       'storage_gb', (p.attributes ->> 'storage_gb')::int,
       'read_mbps', (p.attributes ->> 'read_mbps')::int,
       'interface', (p.attributes ->> 'interface')) as card
from shop.products p
left join shop.brands b on b.brand_id = p.brand_id
where p.category_id = 22
order by product_id;

--Завдання 3.5. Склад замовлення одним рядком

select o.order_id, 
       count(quantity) as items_cnt,
       string_agg(name, '; 'order by sku) as products
from shop.orders o
left join shop.order_items oi on oi.order_id = o.order_id
left join shop.products p on p.product_id = oi.product_id
where country_code = 'PL'
and date_trunc('day', o.created_at) = '2025-12-24'
group by o.order_id
order by o.order_id;

--Завдання 3.6. Категорії кожного бренду

select b.brand_id,
       b.name as brand_name,
       count(p.name) as products_cnt,
       string_agg(p.name, '; ' order by p.name asc) as categories
from shop.products p
join shop.brands b on b.brand_id=p.brand_id
join shop.categories c on c.category_id=p.category_id
group by b.brand_id
order by brand_id;

