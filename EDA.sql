Use DataWarehouseAnalytics;
Select * from INFORMATION_SCHEMA.TABLES;
Select * from INFORMATION_SCHEMA.COLUMNS;
Select * from INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='fact_sales';
Select DISTINCT(country) from gold.dim_customers;
Select DISTINCT category, subcategory, product_name from gold.dim_products;
Select MIN(order_date) as oldest_order_date,
       MAX(order_date) as latest_order_date,
       DATEDIFF(MONTH,MIN(order_date),MAX(order_date)) as date_range
       from gold.fact_sales;
Select MIN(DATEDIFF(YEAR,birthdate,GETDATE())) as Youngest,
       MAX(DATEDIFF(YEAR,birthdate,GETDATE())) as Oldest,
       MAX(DATEDIFF(YEAR,birthdate,GETDATE()))- MIN(DATEDIFF(YEAR,birthdate,GETDATE())) as Age_Range
       from gold.dim_customers;
Select * from gold.fact_sales;
Select SUM(sales_amount) as total_sales,
       COUNT(quantity) as total_items_sold,
       AVG(price) as average_selling_price,
       COUNT(DISTINCT(customer_key)) as Customers_order_placed
from gold.fact_sales;
Select  COUNT(DISTINCT(customer_id)) as total_customers
from gold.dim_customers;
Select COUNT(DISTINCT(product_id)) as total_products
from gold.dim_products;

--- REPORT OF MEASURE EXPLORATION----
Select 'total_sales' as Measure_Name,SUM(sales_amount) as Measure_value from gold.fact_sales
UNION ALL
Select 'total_items_sold' as Measure_Name,COUNT(quantity) as Measure_value from gold.fact_sales
UNION ALL
Select 'average_selling_price' as Measure_Name,AVG(price) as Measure_value from gold.fact_sales
UNION ALL
Select 'Customers_order_placed' as Measure_Name,COUNT(DISTINCT(customer_key)) as Measure_value from gold.fact_sales
UNION ALL
Select 'total_customers' as Measure_Name,COUNT(DISTINCT(customer_id)) as Measure_value from gold.dim_customers
UNION ALL
Select 'total_products' as Measure_Name,COUNT(DISTINCT(product_id)) as Measure_value from gold.dim_products;
-- MAGNITUDE---
select country,count(customer_key) as customers_by_country
from gold.dim_customers
group by country;

select gender,count(customer_key) as customers_by_gender
from gold.dim_customers
group by gender;

select category,count(product_key) as products_by_category
from gold.dim_products
group by category;

select category, AVG(cost) as avg_cost_by_category
from gold.dim_products
group by category;

select category, sum(sales_amount) as revenue
from gold.fact_sales S LEFT JOIN gold.dim_products P
on S.product_key=P.product_key
Group by category;

select concat(first_name,' ',last_name) as customer, sum(sales_amount) as revenue
from gold.fact_sales S LEFT JOIN gold.dim_customers C
on S.customer_key=C.customer_key
Group by first_name,last_name;

select country, sum(quantity) as sales_quantity
from gold.fact_sales S LEFT JOIN gold.dim_customers C
on S.customer_key=C.customer_key
Group by country;

select TOP 5 product_id,product_name, sum(sales_amount) as revenue
from gold.fact_sales S LEFT JOIN gold.dim_products P
on S.product_key=P.product_key
Group by product_id,product_name
ORDER BY revenue DESC;

select TOP 5 product_id,product_name, sum(sales_amount) as revenue
from gold.fact_sales S LEFT JOIN gold.dim_products P
on S.product_key=P.product_key
Group by product_id,product_name
ORDER BY revenue;

