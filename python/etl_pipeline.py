"""
ETL Pipeline for Retail Analytics
- Clean data
- Handle missing values
- Create derived columns
- Load into SQLite database
"""

import pandas as pd
import sqlite3
import os

# Paths
DATA_DIR = "data/raw"
OUTPUT_DIR = "data/processed"
DB_PATH = "retail_analytics.db"

# Use different DB name on Windows to avoid file locking
if os.name == 'nt':
    DB_PATH = "data/retail_analytics.db"

# Create directories
os.makedirs(OUTPUT_DIR, exist_ok=True)

def load_data():
    """Load CSV files"""
    print("Loading data...")
    customers = pd.read_csv(f"{DATA_DIR}/customers.csv")
    products = pd.read_csv(f"{DATA_DIR}/products.csv")
    orders = pd.read_csv(f"{DATA_DIR}/orders.csv")

    print(f"  Customers: {len(customers)} rows")
    print(f"  Products: {len(products)} rows")
    print(f"  Orders: {len(orders)} rows")

    return customers, products, orders

def clean_customers(df):
    """Clean customers data"""
    print("\nCleaning customers...")

    # Check missing values
    missing = df.isnull().sum()
    print(f"  Missing values: {missing.sum()}")

    # Drop rows with missing customer_id or customer_name
    df = df.dropna(subset=['customer_id', 'customer_name'])

    # Fill missing email with placeholder
    df['email'] = df['email'].fillna('unknown@email.com')

    # Fill missing city/state/country
    df['city'] = df['city'].fillna('Unknown')
    df['state'] = df['state'].fillna('Unknown')
    df['country'] = df['country'].fillna('Unknown')

    # Convert dates
    df['signup_date'] = pd.to_datetime(df['signup_date'], errors='coerce')

    # Remove invalid signup dates
    df = df.dropna(subset=['signup_date'])

    print(f"  After cleaning: {len(df)} rows")
    return df

def clean_products(df):
    """Clean products data"""
    print("\nCleaning products...")

    # Check missing values
    missing = df.isnull().sum()
    print(f"  Missing values: {missing.sum()}")

    # Drop rows with missing product_id or product_name
    df = df.dropna(subset=['product_id', 'product_name'])

    # Fill missing category with 'Unknown'
    df['category'] = df['category'].fillna('Unknown')
    df['sub_category'] = df['sub_category'].fillna('Unknown')

    # Ensure price and cost are numeric
    df['price'] = pd.to_numeric(df['price'], errors='coerce').fillna(0)
    df['cost'] = pd.to_numeric(df['cost'], errors='coerce').fillna(0)

    print(f"  After cleaning: {len(df)} rows")
    return df

def clean_orders(df):
    """Clean orders data"""
    print("\nCleaning orders...")

    # Check missing values
    missing = df.isnull().sum()
    print(f"  Missing values: {missing.sum()}")

    # Drop rows with missing order_id
    df = df.dropna(subset=['order_id'])

    # Convert dates
    df['order_date'] = pd.to_datetime(df['order_date'], errors='coerce')

    # Remove invalid dates
    df = df.dropna(subset=['order_date'])

    # Create Year and Month columns
    df['year'] = df['order_date'].dt.year
    df['month'] = df['order_date'].dt.month
    df['year_month'] = df['order_date'].dt.to_period('M').astype(str)

    # Ensure numeric columns
    df['quantity'] = pd.to_numeric(df['quantity'], errors='coerce').fillna(1)
    df['discount'] = pd.to_numeric(df['discount'], errors='coerce').fillna(0)
    df['shipping_cost'] = pd.to_numeric(df['shipping_cost'], errors='coerce').fillna(0)
    df['profit'] = pd.to_numeric(df['profit'], errors='coerce').fillna(0)

    # Calculate revenue
    df['revenue'] = df['quantity'] * df['price'] if 'price' in df.columns else 0

    print(f"  After cleaning: {len(df)} rows")
    print(f"  Date range: {df['order_date'].min()} to {df['order_date'].max()}")
    return df

def load_to_sqlite(customers, products, orders):
    """Load data into SQLite database"""
    print("\nLoading to SQLite...")

    # Remove existing database
    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)

    conn = sqlite3.connect(DB_PATH)

    # Load dataframes to SQLite
    customers.to_sql('customers', conn, if_exists='replace', index=False)
    products.to_sql('products', conn, if_exists='replace', index=False)
    orders.to_sql('orders', conn, if_exists='replace', index=False)

    # Create indexes for better performance
    conn.execute('CREATE INDEX idx_customers_id ON customers(customer_id)')
    conn.execute('CREATE INDEX idx_products_id ON products(product_id)')
    conn.execute('CREATE INDEX idx_orders_customer ON orders(customer_id)')
    conn.execute('CREATE INDEX idx_orders_product ON orders(product_id)')
    conn.execute('CREATE INDEX idx_orders_date ON orders(order_date)')

    conn.commit()
    conn.close()

    print(f"  Database saved to: {DB_PATH}")

def save_processed_data(customers, products, orders):
    """Save processed CSV files"""
    print("\nSaving processed data...")

    customers.to_csv(f"{OUTPUT_DIR}/customers_clean.csv", index=False)
    products.to_csv(f"{OUTPUT_DIR}/products_clean.csv", index=False)
    orders.to_csv(f"{OUTPUT_DIR}/orders_clean.csv", index=False)

    print(f"  Saved to: {OUTPUT_DIR}/")

def verify_data():
    """Verify the loaded data"""
    print("\nVerifying data...")

    conn = sqlite3.connect(DB_PATH)

    # Table counts
    tables = ['customers', 'products', 'orders']
    for table in tables:
        count = pd.read_sql(f"SELECT COUNT(*) as cnt FROM {table}", conn).iloc[0]['cnt']
        print(f"  {table}: {count} rows")

    # Sample queries
    print("\n  Sample: Top 5 orders by profit")
    result = pd.read_sql("""
        SELECT order_id, customer_id, product_id, order_date, profit
        FROM orders
        ORDER BY profit DESC
        LIMIT 5
    """, conn)
    print(result.to_string(index=False))

    conn.close()

if __name__ == "__main__":
    # Load
    customers, products, orders = load_data()

    # Clean
    customers = clean_customers(customers)
    products = clean_products(products)
    orders = clean_orders(orders)

    # Calculate revenue for orders
    # Join with products to get price
    orders = orders.merge(products[['product_id', 'price']], on='product_id', how='left')
    orders['price'] = orders['price'].fillna(0)
    orders['revenue'] = orders['quantity'] * orders['price'] * (1 - orders['discount'])
    orders = orders.drop('price', axis=1)

    # Save processed
    save_processed_data(customers, products, orders)

    # Load to SQLite
    load_to_sqlite(customers, products, orders)

    # Verify
    verify_data()

    print("\n✓ ETL Pipeline completed successfully!")
