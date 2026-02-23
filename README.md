# Retail Analytics Dashboard

End-to-end retail data analytics project with SQL-based insights and Power BI visualization.

## Project Overview

This project analyzes retail sales data to derive actionable business insights including revenue trends, customer segmentation, and cohort retention analysis.

## Architecture

```
Raw Data (CSV) → Python (Cleaning/ETL) → SQLite Database → Power BI Dashboard
```

## File Structure

```
retail-analytics/
├── data/
│   ├── raw/                    # Original CSV files
│   │   ├── customers.csv
│   │   ├── orders.csv
│   │   └── products.csv
│   └── processed/              # Cleaned data exports
├── sql/
│   ├── schema.sql             # Database schema
│   ├── analysis_queries.sql   # Advanced SQL analyses
│   └── export_queries.sql     # Views for Power BI
├── python/
│   ├── data_generator.py      # Generate sample data
│   ├── etl_pipeline.py       # Data cleaning & loading
│   └── requirements.txt       # Python dependencies
├── powerbi/
│   └── retail_dashboard.pbix  # Power BI dashboard
└── README.md
```

## Setup

1. Install Python dependencies:
```bash
pip install -r python/requirements.txt
```

2. Run the ETL pipeline:
```bash
cd python
python etl_pipeline.py
```

3. The database will be created at `data/retail_analytics.db`

## Database Schema

### customers
| Column | Type | Description |
|--------|------|-------------|
| customer_id | TEXT | Unique customer identifier |
| customer_name | TEXT | Customer full name |
| email | TEXT | Customer email |
| signup_date | DATE | Registration date |
| city | TEXT | Customer city |
| state | TEXT | Customer state |
| country | TEXT | Customer country |

### products
| Column | Type | Description |
|--------|------|-------------|
| product_id | TEXT | Unique product identifier |
| product_name | TEXT | Product name |
| category | TEXT | Product category |
| sub_category | TEXT | Product sub-category |
| price | REAL | Product price |
| cost | REAL | Product cost |

### orders
| Column | Type | Description |
|--------|------|-------------|
| order_id | TEXT | Unique order identifier |
| customer_id | TEXT | FK to customers |
| product_id | TEXT | FK to products |
| order_date | DATE | Order date |
| quantity | INTEGER | Quantity ordered |
| discount | REAL | Discount applied |
| shipping_cost | REAL | Shipping cost |
| revenue | REAL | Order revenue |
| profit | REAL | Order profit |

## SQL Analysis

### 1. Revenue Trend Analysis
- Monthly revenue aggregation
- Year-over-year growth calculation
- Revenue by category/sub-category

### 2. Top Customers (Window Functions)
- RANK() and DENSE_RANK() to rank customers by revenue
- Top 10 customers by total spending
- Customer lifetime value calculation

### 3. RFM Segmentation
- **Recency**: Days since last purchase
- **Frequency**: Number of orders
- **Monetary**: Total spending
- Customer segments: Champions, Loyal Customers, At Risk, Lost Customers

### 4. Cohort Retention Analysis
- First purchase month identification
- Monthly cohort retention percentages
- Retention heatmap data

Run analyses:
```bash
sqlite3 data/retail_analytics.db < sql/analysis_queries.sql
```

## Power BI Dashboard

The dashboard includes:
- KPI Cards: Total Revenue, Total Customers, AOV, Retention Rate
- Revenue trend (line chart)
- Top products (bar chart)
- Customer segments (pie/donut chart)
- Cohort retention heatmap
- Revenue by category
- Geographic distribution

## Key Metrics

- Total Revenue: ~$1.4M
- Total Customers: 499
- Average Order Value: $466.98
- Customer Segments: 8 segments including Champions, Loyal Customers, At Risk

## Technologies Used

- Python (pandas, sqlite3)
- SQLite
- Power BI

## License

MIT
