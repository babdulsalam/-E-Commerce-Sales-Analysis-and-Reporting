-- E-Commerce Sales Analysis and Reporting
-- SQL Server / T-SQL. Run setup separately, then import the CSV files
-- before running the analytical queries. See README.md for instructions.
-- All monetary amounts are in the dataset's unspecified currency.
-- Revenue = recorded line total; product cost = quantity * unit_cost.
-- Gross product profit excludes shipping, tax, fees and other overheads.
-- All-order values include pending/cancelled orders; they are not realised revenue.

-- 1. Database setup (run on a fresh database; do not rerun CREATE TABLE
-- against an existing populated database).
IF DB_ID(N'sql_capstone') IS NULL
    EXEC(N'CREATE DATABASE sql_capstone');
GO
USE sql_capstone;
GO

CREATE TABLE dbo.customers (
    customer_id INT PRIMARY KEY,
    customer_name NVARCHAR(100) NOT NULL,
    age INT,
    gender NVARCHAR(10),
    country NVARCHAR(100),
    email NVARCHAR(255) UNIQUE,
    date_joined DATE
);
CREATE TABLE dbo.products (
    product_id INT PRIMARY KEY,
    product_name NVARCHAR(100) NOT NULL,
    category NVARCHAR(100),
    sub_category NVARCHAR(100),
    unit_price DECIMAL(19,2),
    unit_cost DECIMAL(19,2)
);
CREATE TABLE dbo.orders (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES dbo.customers(customer_id),
    order_date DATE,
    order_status NVARCHAR(100),
    payment_method NVARCHAR(100),
    shipping_address NVARCHAR(500)
);
CREATE TABLE dbo.order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT NOT NULL REFERENCES dbo.orders(order_id),
    product_id INT NOT NULL REFERENCES dbo.products(product_id),
    quantity INT,
    total_price DECIMAL(19,2)
);
CREATE TABLE dbo.transactions (
    transaction_id INT PRIMARY KEY,
    order_id INT NOT NULL REFERENCES dbo.orders(order_id),
    transaction_date DATE,
    amount_paid DECIMAL(19,2),
    payment_status NVARCHAR(20)
);
GO

-- STOP HERE until the five CSVs have been imported into their matching tables.
-- Import customers and products first, then orders, then order_items
-- and transactions. Use a CSV-aware importer that preserves quoted newlines
-- in shipping_address and decimal amounts. If tables already exist, skip
-- setup and check their column types before importing/running the queries.

-- 2. Basic exploration
SELECT 'customers' AS dataset, COUNT(*) AS record_count FROM dbo.customers
UNION ALL SELECT 'products', COUNT(*) FROM dbo.products
UNION ALL SELECT 'orders', COUNT(*) FROM dbo.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM dbo.order_items
UNION ALL SELECT 'transactions', COUNT(*) FROM dbo.transactions;

SELECT MIN(order_date) AS earliest_order_date,
       MAX(order_date) AS latest_order_date
FROM dbo.orders;

-- All recorded order-line values, irrespective of order status.
SELECT SUM(oi.total_price) AS recorded_order_value,
       SUM(oi.quantity * p.unit_cost) AS product_cost,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit
FROM dbo.order_items AS oi
JOIN dbo.products AS p ON p.product_id = oi.product_id;

-- 3. Customer analysis
SELECT gender, COUNT(*) AS customer_count
FROM dbo.customers GROUP BY gender ORDER BY customer_count DESC;
SELECT country, COUNT(*) AS customer_count
FROM dbo.customers GROUP BY country ORDER BY customer_count DESC;

-- Age segments: average order count and recorded order value per registered
-- customer, including customers with no orders (zero). All order statuses.
;WITH order_values AS (
    SELECT order_id, SUM(total_price) AS order_value
    FROM dbo.order_items GROUP BY order_id
), customer_totals AS (
    SELECT c.customer_id,
           CASE WHEN c.age IS NULL OR c.age < 0 THEN 'Unknown'
                WHEN c.age < 18 THEN 'Under 18'
                WHEN c.age <= 25 THEN '18-25'
                WHEN c.age <= 35 THEN '26-35'
                WHEN c.age <= 50 THEN '36-50'
                ELSE '51+' END AS age_segment,
           COUNT(o.order_id) AS order_count,
           COALESCE(SUM(ov.order_value), 0) AS recorded_order_value
    FROM dbo.customers AS c
    LEFT JOIN dbo.orders AS o ON o.customer_id = c.customer_id
    LEFT JOIN order_values AS ov ON ov.order_id = o.order_id
    GROUP BY c.customer_id, c.age
)
SELECT age_segment, COUNT(*) AS customer_count,
       AVG(CAST(order_count AS DECIMAL(19,4))) AS average_orders_per_customer,
       AVG(recorded_order_value) AS average_order_value_per_customer
FROM customer_totals GROUP BY age_segment ORDER BY age_segment;

-- Top 10 customers by recorded order value (all statuses).
SELECT TOP (10) c.customer_id,
       SUM(oi.total_price) AS recorded_order_value,
       COUNT(DISTINCT o.order_id) AS orders_with_items
FROM dbo.customers AS c
JOIN dbo.orders AS o ON o.customer_id = c.customer_id
JOIN dbo.order_items AS oi ON oi.order_id = o.order_id
GROUP BY c.customer_id
ORDER BY recorded_order_value DESC, c.customer_id;

-- Top 10 customers by order count, including orders without line items.
SELECT TOP (10) customer_id, COUNT(*) AS order_count
FROM dbo.orders GROUP BY customer_id
ORDER BY order_count DESC, customer_id;

-- 4. Product analysis (all order statuses unless otherwise specified)
SELECT TOP (10) p.product_id, p.product_name,
       SUM(oi.quantity) AS quantity_ordered,
       SUM(oi.total_price) AS recorded_order_value
FROM dbo.products AS p
JOIN dbo.order_items AS oi ON oi.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY recorded_order_value DESC, p.product_id;

SELECT TOP (10) p.product_id, p.product_name,
       SUM(oi.quantity) AS quantity_ordered,
       SUM(oi.total_price) AS recorded_order_value
FROM dbo.products AS p
JOIN dbo.order_items AS oi ON oi.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY quantity_ordered DESC, p.product_id;

-- Category and sub-category totals, separately and jointly.
SELECT p.category, p.sub_category,
       SUM(oi.total_price) AS recorded_order_value,
       SUM(oi.quantity) AS quantity_ordered,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit
FROM dbo.products AS p
JOIN dbo.order_items AS oi ON oi.product_id = p.product_id
GROUP BY p.category, p.sub_category
ORDER BY recorded_order_value DESC;

SELECT p.category,
       SUM(oi.total_price) AS recorded_order_value,
       SUM(oi.quantity) AS quantity_ordered,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit
FROM dbo.products AS p
JOIN dbo.order_items AS oi ON oi.product_id = p.product_id
GROUP BY p.category ORDER BY recorded_order_value DESC;

-- Products without a completed-order sale during the six months ending
-- on the latest order date in the dataset (not today's date).
DECLARE @as_of_date DATE = (SELECT MAX(order_date) FROM dbo.orders);
SELECT p.product_id, p.product_name
FROM dbo.products AS p
WHERE @as_of_date IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.order_items AS oi
      JOIN dbo.orders AS o ON o.order_id = oi.order_id
      WHERE oi.product_id = p.product_id
        AND o.order_status = 'Completed'
        AND o.order_date BETWEEN DATEADD(MONTH, -6, @as_of_date) AND @as_of_date
  )
ORDER BY p.product_id;

-- 5. Order analysis
SELECT order_status, COUNT(*) AS order_count
FROM dbo.orders GROUP BY order_status ORDER BY order_count DESC;

SELECT payment_method, COUNT(*) AS order_count,
       CAST(100.0 * COUNT(*) /
            NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(9,2)) AS percentage_of_orders
FROM dbo.orders GROUP BY payment_method ORDER BY order_count DESC;

-- Aggregate lines to order level first, then group by calendar month.
-- Includes orders without items in order counts, not in monetary totals.
;WITH order_values AS (
    SELECT order_id, SUM(total_price) AS order_value
    FROM dbo.order_items GROUP BY order_id
)
SELECT DATEFROMPARTS(YEAR(o.order_date), MONTH(o.order_date), 1) AS month_start,
       COUNT(*) AS order_count,
       SUM(CASE WHEN o.order_status = 'Completed' THEN 1 ELSE 0 END) AS completed_order_count,
       COALESCE(SUM(ov.order_value), 0) AS recorded_order_value,
       SUM(CASE WHEN o.order_status = 'Completed' THEN COALESCE(ov.order_value, 0)
                ELSE 0 END) AS completed_order_line_revenue
FROM dbo.orders AS o
LEFT JOIN order_values AS ov ON ov.order_id = o.order_id
WHERE o.order_date IS NOT NULL
GROUP BY DATEFROMPARTS(YEAR(o.order_date), MONTH(o.order_date), 1)
ORDER BY month_start;

-- 6. Revenue and gross product profit for completed orders with line items.
SELECT SUM(oi.total_price) AS completed_order_line_revenue,
       SUM(oi.quantity * p.unit_cost) AS product_cost,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit,
       CAST(100.0 * SUM(oi.total_price - oi.quantity * p.unit_cost) /
            NULLIF(SUM(oi.total_price), 0) AS DECIMAL(9,2)) AS gross_margin_pct
FROM dbo.order_items AS oi
JOIN dbo.orders AS o ON o.order_id = oi.order_id
JOIN dbo.products AS p ON p.product_id = oi.product_id
WHERE o.order_status = 'Completed';

-- Gross margins at product, category and category/sub-category level;
-- use completed order lines consistently.
SELECT CASE WHEN GROUPING(p.product_id) = 0 THEN 'Product'
            WHEN GROUPING(p.sub_category) = 0 THEN 'Sub-category'
            ELSE 'Category' END AS analysis_level,
       p.product_id, p.product_name, p.category, p.sub_category,
       SUM(oi.total_price) AS revenue,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit,
       CAST(100.0 * SUM(oi.total_price - oi.quantity * p.unit_cost) /
            NULLIF(SUM(oi.total_price), 0) AS DECIMAL(9,2)) AS gross_margin_pct
FROM dbo.products AS p
JOIN dbo.order_items AS oi ON oi.product_id = p.product_id
JOIN dbo.orders AS o ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed'
GROUP BY GROUPING SETS (
    (p.product_id, p.product_name, p.category, p.sub_category),
    (p.category, p.sub_category), (p.category)
)
ORDER BY analysis_level, gross_margin_pct DESC;

-- Top 5 completed orders by gross margin, grouped by order ID.
SELECT TOP (5) o.order_id, o.order_date,
       SUM(oi.total_price) AS revenue,
       SUM(oi.total_price - oi.quantity * p.unit_cost) AS gross_product_profit,
       CAST(100.0 * SUM(oi.total_price - oi.quantity * p.unit_cost) /
            NULLIF(SUM(oi.total_price), 0) AS DECIMAL(9,2)) AS gross_margin_pct
FROM dbo.orders AS o
JOIN dbo.order_items AS oi ON oi.order_id = o.order_id
JOIN dbo.products AS p ON p.product_id = oi.product_id
WHERE o.order_status = 'Completed'
GROUP BY o.order_id, o.order_date
HAVING SUM(oi.total_price) > 0
ORDER BY gross_margin_pct DESC, o.order_id;

-- 7. Transaction analysis
-- Pending transaction amount is not necessarily an unpaid balance.
SELECT payment_status, COUNT(*) AS transaction_count,
       SUM(amount_paid) AS recorded_transaction_amount
FROM dbo.transactions GROUP BY payment_status
ORDER BY transaction_count DESC;

SELECT COALESCE(SUM(amount_paid), 0) AS recorded_pending_transaction_amount
FROM dbo.transactions WHERE payment_status = 'Pending';

-- Orders without matching transactions: investigate; do not infer payment failure.
SELECT o.order_id, o.order_date, o.order_status
FROM dbo.orders AS o
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.transactions AS t WHERE t.order_id = o.order_id
)
ORDER BY o.order_id;

SELECT COUNT(*) AS orders_without_transactions
FROM dbo.orders AS o
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.transactions AS t WHERE t.order_id = o.order_id
);

SELECT DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1) AS month_start,
       COUNT(*) AS transaction_count,
       SUM(amount_paid) AS recorded_transaction_amount,
       AVG(amount_paid) AS average_transaction_amount
FROM dbo.transactions
WHERE transaction_date IS NOT NULL
GROUP BY DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1)
ORDER BY month_start;

-- 8. Customer repeat-order analysis
-- All statuses. Two or more recorded orders are a repeat-order proxy,
-- not a time-based retention measure or confirmed repeat purchases.
;WITH customer_orders AS (
    SELECT c.customer_id, COUNT(o.order_id) AS order_count
    FROM dbo.customers AS c
    LEFT JOIN dbo.orders AS o ON o.customer_id = c.customer_id
    GROUP BY c.customer_id
)
SELECT COUNT(*) AS registered_customers,
       SUM(CASE WHEN order_count >= 1 THEN 1 ELSE 0 END) AS ordering_customers,
       SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) AS repeat_order_customers,
       CAST(100.0 * SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) /
            NULLIF(COUNT(*), 0) AS DECIMAL(9,2)) AS repeat_share_of_registered_pct,
       CAST(100.0 * SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) /
            NULLIF(SUM(CASE WHEN order_count >= 1 THEN 1 ELSE 0 END), 0)
            AS DECIMAL(9,2)) AS repeat_order_rate_among_ordering_customers_pct
FROM customer_orders;

-- Repeat completed-order rate: customers with at least two completed orders
-- divided by customers with at least one completed order.
;WITH completed_customer_orders AS (
    SELECT customer_id, COUNT(*) AS completed_order_count
    FROM dbo.orders WHERE order_status = 'Completed'
    GROUP BY customer_id
)
SELECT COUNT(*) AS customers_with_completed_orders,
       COALESCE(SUM(CASE WHEN completed_order_count >= 2 THEN 1 ELSE 0 END), 0)
           AS repeat_completed_order_customers,
       CAST(100.0 * SUM(CASE WHEN completed_order_count >= 2 THEN 1 ELSE 0 END) /
            NULLIF(COUNT(*), 0) AS DECIMAL(9,2)) AS repeat_completed_order_rate_pct
FROM completed_customer_orders;

-- Customers purchasing from multiple distinct categories on completed orders.
SELECT o.customer_id, COUNT(DISTINCT p.category) AS distinct_categories
FROM dbo.orders AS o
JOIN dbo.order_items AS oi ON oi.order_id = o.order_id
JOIN dbo.products AS p ON p.product_id = oi.product_id
WHERE o.order_status = 'Completed'
GROUP BY o.customer_id
HAVING COUNT(DISTINCT p.category) > 1
ORDER BY distinct_categories DESC, o.customer_id;

-- 9. Data quality checks
SELECT o.order_id, o.order_status
FROM dbo.orders AS o
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.order_items AS oi WHERE oi.order_id = o.order_id
)
ORDER BY o.order_id;

SELECT COUNT(*) AS orders_without_items
FROM dbo.orders AS o
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.order_items AS oi WHERE oi.order_id = o.order_id
);

SELECT COUNT(*) AS line_price_mismatches
FROM dbo.order_items AS oi
JOIN dbo.products AS p ON p.product_id = oi.product_id
WHERE oi.total_price <> oi.quantity * p.unit_price
   OR oi.total_price IS NULL OR oi.quantity IS NULL OR p.unit_price IS NULL;

-- Referential checks (normally zero when foreign keys are enforced).
SELECT 'orders_without_customer' AS check_name, COUNT(*) AS issue_count
FROM dbo.orders AS o LEFT JOIN dbo.customers AS c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'items_without_order_or_product', COUNT(*)
FROM dbo.order_items AS oi
LEFT JOIN dbo.orders AS o ON o.order_id = oi.order_id
LEFT JOIN dbo.products AS p ON p.product_id = oi.product_id
WHERE o.order_id IS NULL OR p.product_id IS NULL
UNION ALL
SELECT 'transactions_without_order', COUNT(*)
FROM dbo.transactions AS t LEFT JOIN dbo.orders AS o ON o.order_id = t.order_id
WHERE o.order_id IS NULL;
