/*
===============================================================================
Advanced Data Analytics - DataWarehouseAnalytics (SQL Server)
===============================================================================
Author : Bhuvaneswari Sura
Covers :
    1. Change over time analysis   (sales by year / month / year-month)
    2. Cumulative analysis         (running totals, moving average)
    3. Performance analysis        (MoM, YoY, vs average, by product)
    4. Part-to-whole analysis      (category share of revenue)
    5. Data segmentation           (product cost bands, VIP/Regular/New customers)
    6. Customer report             (gold.report_customers view)
Reference: Data With Baraa - SQL Data Analytics project
===============================================================================
*/
Use DataWarehouseAnalytics;
Select * from gold.fact_sales;
Select * from gold.dim_products;
--- SALES BY YEAR  ---
Select SUM(sales_amount) as total_sales_amount,
DATEPART(YEAR,order_date) as Order_Year,
COUNT(DISTINCT(customer_key)) as total_customers,
SUM(quantity) as total_quantities
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATEPART(YEAR,order_date)
ORDER BY total_sales_amount DESC;
--- Sales grew strongly over time, peaking in 2013 (almost 3x 2012).
--- Note: the data only runs from 29 Dec 2010 to 28 Jan 2014, so 2010 and 2014 are partial years;
--- the low 2014 figure reflects one month of data, not a real drop. ------


--- SALES BY MONTH ---
Select SUM(sales_amount) as total_sales_amount,
DATEPART(MONTH,order_date) as Order_Month,
COUNT(DISTINCT(customer_key)) as total_customers,
SUM(quantity) as total_quantities
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATEPART(MONTH,order_date)
ORDER BY total_sales_amount DESC;
-- December has the most sales maybe because of December Christmas season---

-- SALES BY MONTH AND YEAR---
Select SUM(sales_amount) as total_sales_amount,
DATETRUNC(MONTH,order_date) as Order_Month_Year,
COUNT(DISTINCT(customer_key)) as total_customers,
SUM(quantity) as total_quantities
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH,order_date)
ORDER BY Order_Month_Year DESC;

--- Sales per month and Running Sales over time--
Select total_sales_amount,formated_date,
SUM(total_sales_amount) OVER(ORDER BY formated_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) Running_total_Sales
from(
Select SUM(sales_amount) as total_sales_amount,
DATETRUNC(MONTH,order_date) as formated_date
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH,order_date)) as t;

--- Sales per month and Running Sales over year--
Select total_sales_amount,formated_date,
SUM(total_sales_amount) OVER(PARTITION BY YEAR(formated_date) ORDER BY formated_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) Running_total_Sales_over_year
from(
Select SUM(sales_amount) as total_sales_amount,
DATETRUNC(MONTH,order_date) as formated_date
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH,order_date)) as t;

-- Sales per year and running total sales---
Select total_sales_amount,formated_date,
SUM(total_sales_amount) OVER(ORDER BY formated_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) Running_total_Sales
from(
Select SUM(sales_amount) as total_sales_amount,
DATETRUNC(YEAR,order_date) as formated_date
from gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(YEAR,order_date)) as t;

---- Moving average over three years (current year + 2 preceding years)---
Select Order_year,total_Sales_per_year,
AVG(total_Sales_per_year) OVER(ORDER BY Order_year ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) moving_sales
from
(Select YEAR(order_date) Order_year,
SUM(sales_amount) as total_Sales_per_year
from gold.fact_sales
where order_date IS NOT NULL
GROUP BY YEAR(order_date)) as t;

--- Performance Analysis MONTH WISE---
WITH Sales_Prev_Month as (
   Select Formatted_Date,total_sales,
   LAG(total_sales,1) OVER(Order BY Formatted_Date) as previous_month_sale
   from(
	Select 
	DATETRUNC(Month, order_date) as Formatted_Date,
	SUM(sales_amount) as total_sales
	from gold.fact_sales
	where order_date IS NOT NULL
	GROUP BY DATETRUNC(Month, order_date)) t
)
Select *,
total_sales-previous_month_sale as Perfomance
from Sales_Prev_Month;

--- Performance Analysis YEAR WISE---
WITH Sales_Prev_Year as (
   Select Formatted_Date,total_sales, AVG(total_sales) OVER() as average_sales,
   LAG(total_sales,1) OVER(Order BY Formatted_Date) as previous_year_sale
   from(
	Select 
	YEAR(order_date) as Formatted_Date,
	SUM(sales_amount) as total_sales
	from gold.fact_sales
	where order_date IS NOT NULL
	GROUP BY YEAR(order_date)) t
)
Select *,
total_sales-previous_year_sale as Prev_Year_Comparision,
total_sales-average_sales as AVG_Sales_comparision
from Sales_Prev_Year;

----- BY PRODUCT PERFORMANCE ANALYSIS---


--product_key,sales_amount,order_date from gold.fact_sales
--product_name, product_key from  gold.dim_products;

With sales_By_product as(
	select YEAR(order_date) order_year, p.product_name, 
	SUM(sales_amount) sales_by_product
	from gold.fact_sales as s
	INNER JOIN gold.dim_products as p on s.product_key=p.product_key
	WHERE order_date is NOT NULL
	group by product_name,YEAR(order_date)
) 
Select order_year,product_name,sales_by_product,
AVG(sales_by_product) OVER(PARTITION BY product_name) avg_sales,
sales_by_product-AVG(sales_by_product) OVER(PARTITION BY product_name) diff_avg,
CASE WHEN sales_by_product-AVG(sales_by_product) OVER(PARTITION BY product_name)>0 THEN 'GOOD'
     WHEN sales_by_product-AVG(sales_by_product) OVER(PARTITION BY product_name)<0 THEN 'BAD'
	 ELSE 'OKAY'
END as AVG_COMPARISION,
LAG(sales_by_product) OVER(PARTITION BY product_name ORDER BY order_year) as prev_sales,
sales_by_product-LAG(sales_by_product) OVER(PARTITION BY product_name ORDER BY order_year) diff_prev
from sales_By_product
Order by product_name,order_year;

---- PART TO WHOLE ANALYSIS--------

--product_key,category,sales_amount-----
Select 
category,sales_of_category,
SUM(sales_of_category) OVER() total_sales,
CONCAT(ROUND((CAST(sales_of_category as float)/SUM(sales_of_category) OVER())*100,2),' %')percentage_of_contribution
from
(
	select category,
	SUM(sales_amount) sales_of_category
	from 
	gold.fact_sales as s
	INNER JOIN gold.dim_products as p on s.product_key=p.product_key
	WHERE order_date is NOT NULL
	Group by category 
) t 
order by sales_of_category DESC;

-- DATA SEGMENTATION---
--Segment products into cost ranges and count how many products fall into each segment. 
select TOP 10 product_id,product_name,category,cost from gold.dim_products as p;

Select 
MAX(cost) as MAXIMUM_COST,
MIN(cost) as MINIMUM_COST,
AVG(cost) as AVG_COST
from gold.dim_products;

 WITH Categorized_data as
 (
	select 
	product_id,product_name,category,cost,
	AVG(cost) OVER() as AVG_COST,
	CASE WHEN cost>AVG(cost) OVER() THEN 'HIGH-PRICE'
		 WHEN cost<AVG(cost) OVER() and cost !=0 THEN 'LOW-PRICE'
		 WHEN cost=0 THEN 'ZERO-PRICE'
		 ELSE 'INVALID COST'
		 END as cost_range
	from gold.dim_products as p
)
Select cost_range, count(*) no_of_products
from Categorized_data
GROUP BY cost_range;

/*
HIGH-PRICE	106
LOW-PRICE	187
ZERO-PRICE	2
*/


/*
Group customers into three segments based on their spending behavior:
- VIP customers with at least 12 months of history and spending more than £5,000.
- Regular customers with at least 12 months of history but spending £5,000 or less.
- New customers with a lifespan less than 12 months.
Find the total number of customers by each group.
*/
--First we have to find the spending of each customer and the number of months of each customer.

WITH customer_categorized_data as(
	select 
	C.customer_key,
	SUM(sales_amount) total_spending,
	MIN(order_date) as first_date,
	MAX(order_date) as last_date,
	DATEDIFF(MONTH,MIN(order_date),MAX(order_date)) as months_history,
	CASE WHEN DATEDIFF(MONTH,MIN(order_date),MAX(order_date))>=12 AND SUM(sales_amount)>5000 THEN 'VIP'
		 WHEN DATEDIFF(MONTH,MIN(order_date),MAX(order_date))>=12 AND SUM(sales_amount)<=5000 THEN 'Regular'
		 ELSE 'NEW'
	END as customer_category
	from 
	gold.dim_customers as C LEFT JOIN gold.fact_sales as S
	ON C.customer_key=S.customer_key
	group by C.customer_key
)
select customer_category,count(*) category_count
from customer_categorized_data
group by customer_category;

/*
Regular	2198
VIP	1655
NEW	14631
*/


/*
Now we are going to write our customer report.
The purpose is: This report consolidates key customer metrics and behaviors.  
Highlights.  
\- Gathers essential fields such as names, ages, and transaction details.  
\- Segments customers into categories (VIP, regular, new) and age groups.  
\- Aggregates customer-level metrics, such as total orders, total sales, total quantity purchased, and total product lifespan.  
\- Calculates valuable KPIs: recency (like most since last order), average order value, and average monthly spend.
*/
GO
CREATE VIEW gold.report_customers AS

WITH BASE_DATA AS
(
    SELECT
        S.customer_key,
        C.customer_number,
        S.order_number,
        S.order_date,
        S.sales_amount,
        S.quantity,
        CONCAT(C.first_name, ' ', C.last_name) AS full_name,
        DATEDIFF(YEAR, C.birthdate, GETDATE()) AS age
    FROM gold.fact_sales AS S
    LEFT JOIN gold.dim_customers AS C
        ON S.customer_key = C.customer_key
),
Customer_Aggregation AS
(
    SELECT
        customer_key,
        customer_number,
        full_name,
        age,
        COUNT(DISTINCT order_number) AS total_orders,
        SUM(sales_amount) AS total_sales,
        SUM(quantity) AS quantity_purchased,
        DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan,
        MAX(order_date) AS last_order_date
    FROM BASE_DATA
    GROUP BY
        customer_key,
        customer_number,
        full_name,
        age
),
Final_Transformed_Data AS
(
    SELECT
        customer_key,
        customer_number,
        full_name,
        total_sales,
        lifespan AS months_history,
        age,
        total_orders,
        quantity_purchased,
        last_order_date,

        CASE
            WHEN age < 20 THEN 'Under 20'
            WHEN age < 40 THEN 'Under 40'
            ELSE '40 and above'
        END AS age_category,

        CASE
            WHEN lifespan >= 12 AND total_sales > 5000 THEN 'VIP'
            WHEN lifespan >= 12 AND total_sales <= 5000 THEN 'Regular'
            ELSE 'NEW'
        END AS customer_category

    FROM Customer_Aggregation
)
SELECT
    customer_key,
    customer_number,
    full_name,

    DATEDIFF(MONTH, last_order_date, GETDATE()) AS recency,

    CAST(total_sales AS DECIMAL(18,2))
        / NULLIF(total_orders, 0) AS average_order_value,

    CAST(total_sales AS DECIMAL(18,2))
        / NULLIF(
            CASE WHEN months_history = 0 THEN 1
                 ELSE months_history
            END, 0
        ) AS average_monthly_spending,

    total_sales,
    customer_category,
    age_category,
    age,
    total_orders,
    quantity_purchased,
    months_history

FROM Final_Transformed_Data;

select * from gold.report_customers;
