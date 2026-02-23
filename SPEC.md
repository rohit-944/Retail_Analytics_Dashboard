# Retail Analytics & Customer Intelligence System

## Project Overview
- **Project Name**: Retail Analytics Dashboard
- **Type**: End-to-end data analytics project
- **Core Functionality**: Comprehensive retail data analysis with SQL-based insights and Power BI visualization
- **Target Users**: Data analysts, business stakeholders, hiring managers

---

## Architecture

```
Raw Data (CSV) → Python (Cleaning/ETL) → SQLite Database → Power BI Dashboard
```

---

## Data Schema

### customers table
| Column | Type | Description |
|--------|------|-------------|
| customer_id | TEXT | Unique customer identifier |
| customer_name | TEXT | Customer full name |
| email | TEXT | Customer email |
| signup_date | DATE | When customer registered |
| city | TEXT | Customer city |
| state | TEXT | Customer state |
| country | TEXT | Customer country |

### products table
| Column | Type | Description |
|--------|------|-------------|
| product_id | TEXT | Unique product identifier |
| product_name | TEXT | Product name |
| category | TEXT | Product category |
| sub_category | TEXT | Product sub-category |
| price | REAL | Product price |
| cost | REAL | Product cost |

### orders table
| Column | Type | Description |
|--------|------|-------------|
| order_id | TEXT | Unique order identifier |
| customer_id | TEXT | FK to customers |
| product_id | TEXT | FK to products |
| order_date | DATE | Order date |
| quantity | INTEGER | Quantity ordered |
| discount | REAL | Discount applied |
| shipping_cost | REAL | Shipping cost |
| profit | REAL | Profit from order |

---

## SQL Analysis Requirements

### 1. Revenue Trend Analysis
- Monthly revenue aggregation
- Year-over-year growth calculation
- Revenue by category/sub-category

### 2. Top Customers (Window Functions)
- RANK() or DENSE_RANK() to rank customers by revenue
- Top 10 customers by total spending
- Customer lifetime value calculation

### 3. RFM Segmentation
- **Recency**: Days since last purchase
- **Frequency**: Number of orders
- **Monetary**: Total spending
- Customer segments: Champions, Loyal Customers, At Risk, Lost Customers, etc.

### 4. Cohort Retention Analysis
- First purchase month identification
- Monthly cohort retention percentages
- Retention heatmap data

---

## Dashboard Requirements (Power BI)

### KPI Cards
- Total Revenue
- Total Customers
- Average Order Value (AOV)
- Retention Rate

### Visualizations
- Revenue trend (line chart)
- Top products (bar chart)
- Customer segments (pie/donut chart)
- Cohort retention heatmap
- Revenue by category
- Geographic distribution

---

## File Structure

```
retail-analytics/
├── data/
│   ├── raw/
│   │   ├── customers.csv
│   │   ├── orders.csv
│   │   └── products.csv
│   └── processed/
├── sql/
│   ├── schema.sql
│   ├── analysis_queries.sql
│   └── export_queries.sql
├── python/
│   ├── data_generator.py
│   ├── etl_pipeline.py
│   └── requirements.txt
├── powerbi/
│   └── retail_dashboard.pbix
└── README.md
```

---

## Success Criteria
- [ ] Clean dataset with no missing values in key columns
- [ ] Properly normalized SQLite database
- [ ] All 4 SQL analyses working correctly
- [ ] Power BI dashboard with all required visualizations
- [ ] Ready-to-present portfolio piece
