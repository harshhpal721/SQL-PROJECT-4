-- reports for the shop

-- What needs reordering?
SELECT * FROM low_stock;

-- All bills, newest first
SELECT * FROM bills ORDER BY sale_date DESC;

-- Monthly revenue and profit
SELECT strftime('%Y-%m', sale_date) AS month, SUM(total) AS revenue, SUM(profit) AS profit
FROM bills GROUP BY month;

-- Best-selling products
SELECT p.name, SUM(i.quantity) AS units_sold,
       SUM(i.quantity * i.unit_price) AS revenue
FROM sale_items i JOIN products p USING (product_id)
GROUP BY p.product_id ORDER BY units_sold DESC LIMIT 5;

-- Top customers
SELECT customer, COUNT(*) AS visits, SUM(total) AS spent
FROM bills WHERE customer <> 'Walk-in'
GROUP BY customer ORDER BY spent DESC;

-- Value of stock on hand (at cost)
SELECT category, SUM(stock * cost_price) AS stock_value
FROM products GROUP BY category ORDER BY stock_value DESC;
