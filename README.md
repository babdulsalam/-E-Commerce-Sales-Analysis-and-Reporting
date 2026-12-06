# E-Commerce Sales Analysis and Reporting

## Project overview

A SQL capstone project exploring e-commerce sales, customer behaviour, product profitability, order activity and payment transactions. The objective is to turn relational business data into useful information for commercial, finance and reporting teams.

The repository includes five CSV datasets, a SQL Server (T-SQL) script and two PDF reporting documents.

## Dataset

| Dataset | Records | Description |
|---|---:|---|
| [Customers](customers.csv) | 100 | Customer demographics and registration details |
| [Products](products.csv) | 50 | Product categories, unit prices and unit costs |
| [Orders](orders.csv) | 200 | Order dates, statuses and payment methods |
| [Order items](order_items.csv) | 500 | Products, quantities and line totals |
| [Transactions](transactions.csv) | 150 | Transaction dates, amounts and payment statuses |
| **Total** | **1,000** | Records across five related tables |

Order dates range from **30 October 2023 to 27 October 2024**. The original data provider, currency and whether the data is synthetic are not documented.

### Database relationships

- Customers to orders: customer_id
- Orders to order items: order_id
- Products to order items: product_id
- Orders to transactions: order_id

The SQL script defines primary and foreign keys for the five tables.

## Analysis and technical skills

| Analysis | SQL techniques and measures |
|---|---|
| Customer analysis | Demographics, age segments, customer-level aggregation, top customers, repeat-order rates |
| Product analysis | Revenue and quantity rankings, category and sub-category performance, products without recent completed sales |
| Sales reporting | Recorded order values, calendar-month trends, order counts and completed-order revenue |
| Profitability | Product costs, gross product profit and margins at order, product and category levels |
| Orders and payments | Order status, payment method shares, transaction status and monthly transaction trends |
| Data quality | Missing transaction or order-item records, line-price reconciliation and referential checks |

The revised SQL uses INNER JOIN, LEFT JOIN, GROUP BY, HAVING, CASE, common table expressions, window functions, GROUPING SETS, NOT EXISTS and date functions. Monetary fields use decimal data types to preserve precision.

## Verified findings

These figures were independently recalculated from the repository CSV files during the review. They are dataset observations, not claims about the results of a live SQL Server execution or about real-world business impact.

### Order and payment activity

| Order status | Orders | Share |
|---|---:|---:|
| Completed | 70 | 35% |
| Cancelled | 68 | 34% |
| Pending | 62 | 31% |
| **Total** | **200** | **100%** |

| Payment method (orders) | Orders | Share |
|---|---:|---:|
| Credit Card | 75 | 37.5% |
| Bank Transfer | 73 | 36.5% |
| PayPal | 52 | 26.0% |

Of the 150 transaction records, 82 (54.7%) are marked Paid and 68 (45.3%) Pending. Transaction counts are not the same as order counts.

### Revenue and profitability

| Metric | Amount |
|---|---:|
| Recorded line value, all order statuses | 419,144.97 |
| Completed-order line revenue | 143,253.66 |
| Product cost on completed-order lines | 87,279.53 |
| Gross product profit on completed-order lines | 55,974.13 |
| Gross product margin on completed-order lines | 39.07% |

Amounts are presented without a currency symbol because the dataset currency is unspecified.

- Revenue is based on the recorded order-item line total.
- Product cost is quantity multiplied by unit cost.
- Gross product profit is line revenue less product cost; it excludes shipping, taxes, payment fees and other overheads.
- Completed-order line revenue is not necessarily cash received. All-status line values include pending and cancelled orders and must not be interpreted as realised revenue.
- Orders without line items cannot contribute to the line-based monetary totals.

### Customer activity

- 89 of 100 registered customers have at least one recorded order.
- 57 customers have two or more recorded orders.
- Repeat-order share among all registered customers: 57%.
- Repeat-order rate among customers with at least one order: 64.04%.

These figures include all order statuses. They describe repeat ordering, not confirmed repeat purchases or time-based customer retention. The SQL also includes a separate repeat completed-order rate.

### Data quality

- 92 of 200 orders (46%) have no matching transaction record.
- 10 of 200 orders (5%) have no matching order-item record.
- All 500 order-item line totals agree with quantity multiplied by product unit price.
- No orphaned customer, product or order references were found across the five CSV files.

Missing records require investigation; they are not proof of failed payments, lost sales or fraud.

## Business relevance

The analysis provides a basis for monitoring order completion, comparing product performance, reviewing gross product margins and investigating gaps in transactional records. It could support commercial and finance reporting after the underlying definitions, data completeness and outputs have been validated.

## Project files

- [SQL capstone script](Sql_capstone_project.sql) — database setup, analysis and validation queries.
- [E-commerce sales dashboard (PDF)](E-Commerce%20Sales%20%20Analysis%20and%20Reporting%20Dashboard.pdf) — existing dashboard export.
- [SQL capstone project documentation (PDF)](Sql%20Capastone%20Project.pdf) — existing project document.
- Five CSV files linked in the dataset table above.

The existing PDF documents have not been regenerated or checked against the revised SQL. They may contain earlier calculations.

## How to run the project

1. Download or clone this repository and open the SQL script in SQL Server Management Studio (SSMS) or a SQL Server-compatible query editor.
2. On a fresh SQL Server database, execute only Section 1 (database and table setup), stopping at the import comment. The script creates or selects a database called sql_capstone. Do not rerun the CREATE TABLE statements against existing tables.
3. Import the CSVs into their corresponding existing dbo tables, in this order: customers, products, orders, order_items, transactions. Use a CSV-aware import method that supports quoted multiline fields in orders.csv; preserve decimal amounts, dates and IDs. If necessary, use staging tables and explicit column mappings before inserting into the target tables.
4. Run Sections 2–9 after the import. Check that the row counts are 100 customers, 50 products, 200 orders, 500 order items and 150 transactions.
5. Compare the query outputs with the verified findings and investigate discrepancies before using them in reports.

## Limitations and next steps

- The revised SQL is written for SQL Server; it has been reviewed and its headline metrics cross-checked against the CSVs, but has not been executed end to end on a SQL Server instance during this review.
- The data source, currency and real/synthetic status need documenting. Confirm that the customer names, emails and shipping addresses are synthetic or authorised for public sharing; otherwise anonymise them before publication.
- Existing dashboards and documentation should be reconciled with the corrected SQL.
- A time-based retention measure would require a defined cohort, observation window and qualifying purchase event.
- Reconcile missing order and transaction records before drawing conclusions about payments or actual revenue.

