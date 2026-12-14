-- shop database
-- products, customers and sales for a small shop

PRAGMA foreign_keys = ON;

create table products (
  product_id integer primary key,
  name text not null unique,
  category text not null,
  cost_price numeric not null check (cost_price >= 0),
  sell_price numeric not null check (sell_price >= 0),
  stock integer not null default 0 check (stock >= 0),
  reorder_level integer not null default 10
);

create table customers (
  customer_id integer primary key,
  name text not null,
  phone text unique
);

-- one row per bill. customer_id is empty for walk-in
create table sales (
  sale_id integer primary key,
  customer_id integer references customers(customer_id),
  sale_date text not null default (date('now','localtime'))
);

-- items inside a bill
-- price is saved here so old bills don't change if the price changes
create table sale_items (
  sale_id integer not null references sales(sale_id) on delete cascade,
  product_id integer not null references products(product_id),
  quantity integer not null check (quantity > 0),
  unit_price numeric not null,
  unit_cost numeric not null,
  primary key (sale_id, product_id)
);


-- don't allow selling more than we have
create trigger check_stock before insert on sale_items
when new.quantity > (select stock from products where product_id = new.product_id)
begin
  select raise(abort, 'Not enough stock');
end;

create trigger reduce_stock after insert on sale_items
begin
  update products set stock = stock - new.quantity where product_id = new.product_id;
end;

-- if an item is removed from a bill, put the stock back
create trigger restore_stock after delete on sale_items
begin
  update products set stock = stock + old.quantity where product_id = old.product_id;
end;

-- editing would mess up stock, so delete and add again
create trigger no_edit_items before update on sale_items
begin
  select raise(abort, 'Delete and re-add the sale item instead');
end;


create view low_stock as
select name, stock, reorder_level
from products
where stock <= reorder_level;

create view bills as
select s.sale_id, s.sale_date,
  coalesce(c.name, 'Walk-in') as customer,
  round(sum(i.quantity * i.unit_price), 2) as total,
  round(sum(i.quantity * (i.unit_price - i.unit_cost)), 2) as profit
from sales s
join sale_items i on i.sale_id = s.sale_id
left join customers c on c.customer_id = s.customer_id
group by s.sale_id;


-- sample data

insert into products (name, category, cost_price, sell_price, stock) values
('Rice 1kg', 'Grocery', 50, 65, 100),
('Sugar 1kg', 'Grocery', 38, 45, 60),
('Tea 250g', 'Grocery', 90, 120, 12),
('Soap', 'Personal care', 25, 35, 80),
('Notebook', 'Stationery', 30, 45, 40),
('Pen', 'Stationery', 5, 10, 200);

insert into customers (name, phone) values
('Asha', '9000000001'),
('Ravi', '9000000002');

insert into sales values (1, 1, '2026-12-01');
insert into sales values (2, 2, '2026-12-05');
insert into sales values (3, null, '2026-12-10');
insert into sales values (4, 1, '2026-12-12');

-- sale_id, product_id, qty, price, cost
insert into sale_items values (1, 1, 5, 65, 50);
insert into sale_items values (1, 3, 2, 120, 90);
insert into sale_items values (2, 4, 6, 35, 25);
insert into sale_items values (2, 6, 10, 10, 5);
insert into sale_items values (3, 3, 3, 120, 90);
insert into sale_items values (4, 2, 4, 45, 38);
insert into sale_items values (4, 5, 8, 45, 30);
