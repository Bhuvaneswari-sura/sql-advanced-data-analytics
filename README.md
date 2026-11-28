# SQL Advanced Data Analytics: Sales Trends, Performance and Customer Report

An end-to-end analysis of a retail sales data warehouse in **SQL Server (T-SQL)**. Starting from a star schema (`gold.fact_sales`, `gold.dim_customers`, `gold.dim_products`), I track how sales change over time, measure year-on-year and product-level performance, break revenue down by category, segment products and customers, and finish with a reusable **customer report view** for BI tools.

**Tools:** SQL Server 2022, SQL Server Management Studio (SSMS)

---

## Dataset

The `DataWarehouseAnalytics` database comes from the [Data With Baraa SQL Data Analytics project](https://github.com/DataWithBaraa/sql-data-analytics-project). It holds about 60,000 sales lines, 18,000 customers and 295 products for a bike and accessories retailer.

| Table | Grain | Key columns used |
|:--|:--|:--|
| `gold.fact_sales` | one row per order line | `order_date`, `sales_amount`, `quantity`, `customer_key`, `product_key` |
| `gold.dim_customers` | one row per customer | `first_name`, `last_name`, `birthdate`, `customer_number` |
| `gold.dim_products` | one row per product | `product_name`, `category`, `cost` |

Orders run from **29 Dec 2010 to 28 Jan 2014**, so 2010 and 2014 are only partial years.

---

## Analyses

All queries are in [`scripts/Advanced_Data_Analytics.sql`](scripts/Advanced_Data_Analytics.sql).

### 1. Change over time
Sales, distinct customers and quantity by year, by month, and by year-month, using `DATEPART()` and `DATETRUNC()`.

### 2. Cumulative analysis
- Running total of monthly sales across the whole period, and reset within each year (`SUM() OVER (PARTITION BY YEAR(...) ORDER BY ...)`).
- Running total of yearly sales.
- Moving average of yearly sales over a 3-year window (`ROWS BETWEEN 2 PRECEDING AND CURRENT ROW`).

### 3. Performance analysis
- Month-on-month and year-on-year change with `LAG()`.
- Each year compared with the all-time average year.
- **Product performance:** every product's yearly sales compared with its own average (flagged `GOOD` / `BAD` / `OKAY`) and with its previous year.

### 4. Part-to-whole analysis
Each product category's share of total revenue.

### 5. Data segmentation
- **Products** grouped into cost bands against the average product cost.
- **Customers** grouped by spending and history:
  - **VIP:** 12+ months of history and more than £5,000 spent
  - **Regular:** 12+ months of history and £5,000 or less
  - **New:** under 12 months of history

### 6. Customer report (`gold.report_customers` view)
One view that brings the key customer metrics together, ready for Power BI or Tableau:
- names, age and age group
- VIP / Regular / New segment
- total orders, total sales, quantity bought, months of history
- KPIs: **recency** (months since last order), **average order value**, **average monthly spend**

Built in three CTE stages: base data → customer-level aggregation → segmentation and KPIs.

---

## Key findings

| Year | Total sales | Customers | Quantity |
|--:|--:|--:|--:|
| 2010* | 43,419 | 14 | 14 |
| 2011 | 7,075,088 | 2,216 | 2,216 |
| 2012 | 5,842,231 | 3,255 | 3,397 |
| 2013 | 16,344,878 | 17,427 | 52,807 |
| 2014* | 45,642 | 834 | 1,970 |

\* partial year (2010 covers only late December; 2014 only January)

- **2013 was the standout year.** Sales almost tripled on 2012 and the customer base grew more than fivefold. The apparent "drop" in 2014 is because the data stops at the end of January 2014, not a real collapse.
- **Seasonality:** December is the strongest month (£3.21M across all years), followed by November and June, which points to holiday-season demand. January and February are the weakest.
- **Revenue is concentrated in one category:** Bikes bring in **96.5%** of sales, Accessories 2.4% and Clothing 1.2%. The business depends heavily on one product line, so Accessories and Clothing are an opportunity for cross-selling.
- **Products:** 106 products are priced above the average cost and 187 below (2 have a cost of zero).
- **Customers:** 14,631 New, 2,198 Regular and 1,655 VIP. Most customers are recent, so retention is where the growth is.

---

## How to run

1. Install SQL Server 2022 (Express or Developer) and SSMS.
2. Restore `DataWarehouseAnalytics.bak` from the [source repository](https://github.com/DataWithBaraa/sql-data-analytics-project) (`01_datasets` folder), or build the database with its `00_init_database.sql` script.
3. Open `scripts/Advanced_Data_Analytics.sql` in SSMS and run the sections one at a time.

`DATETRUNC()` needs SQL Server 2022 or newer.

---

## Skills shown

Aggregations and `GROUP BY` · date functions (`DATEPART`, `DATETRUNC`, `YEAR`) · window functions (`SUM/AVG OVER`, `PARTITION BY`, frame clauses, `LAG`) · CTEs and subqueries · `CASE` segmentation · joins across a star schema · building a reporting view

---

## Credits

Dataset and project structure from **Data With Baraa**: [SQL Data Analytics project](https://github.com/DataWithBaraa/sql-data-analytics-project) and the [advanced analytics video](https://www.youtube.com/watch?v=2jGhQpbzHes). The queries, comments and findings in this repository are my own work as I followed along.

**Author:** Bhuvaneswari Sura, MSc Data Science and Analytics, University of Leeds
