"""
Data Generator for Retail Analytics Project
Generates realistic synthetic retail data for customers, products, and orders
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import random
import os

# Set random seed for reproducibility
np.random.seed(42)
random.seed(42)

# Output directories
OUTPUT_DIR = "data/raw"
os.makedirs(OUTPUT_DIR, exist_ok=True)

# ============================================
# 1. GENERATE CUSTOMERS
# ============================================

def generate_customers(n_customers=500):
    """Generate customer data"""

    # Sample data for realistic generation
    first_names = ["James", "Mary", "John", "Patricia", "Robert", "Jennifer",
                   "Michael", "Linda", "William", "Elizabeth", "David", "Barbara",
                   "Richard", "Susan", "Joseph", "Jessica", "Thomas", "Sarah",
                   "Charles", "Karen", "Christopher", "Nancy", "Daniel", "Lisa",
                   "Matthew", "Betty", "Anthony", "Margaret", "Mark", "Sandra"]

    last_names = ["Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia",
                  "Miller", "Davis", "Rodriguez", "Martinez", "Hernandez", "Lopez",
                  "Gonzalez", "Wilson", "Anderson", "Thomas", "Taylor", "Moore",
                  "Jackson", "Martin", "Lee", "Perez", "Thompson", "White"]

    cities_by_state = {
        "California": ["Los Angeles", "San Diego", "San Francisco", "San Jose", "Sacramento"],
        "Texas": ["Houston", "Dallas", "Austin", "San Antonio", "Fort Worth"],
        "Florida": ["Miami", "Orlando", "Tampa", "Jacksonville", "Fort Lauderdale"],
        "New York": ["New York City", "Buffalo", "Rochester", "Syracuse", "Albany"],
        "Illinois": ["Chicago", "Aurora", "Naperville", "Rockford", "Joliet"],
        "Pennsylvania": ["Philadelphia", "Pittsburgh", "Allentown", "Erie", "Reading"],
        "Ohio": ["Columbus", "Cleveland", "Cincinnati", "Toledo", "Akron"],
        "Georgia": ["Atlanta", "Augusta", "Savannah", "Columbus", "Macon"],
        "North Carolina": ["Charlotte", "Raleigh", "Greensboro", "Durham", "Winston-Salem"],
        "Michigan": ["Detroit", "Grand Rapids", "Warren", "Sterling Heights", "Ann Arbor"]
    }

    countries = ["United States"]

    customers = []
    base_date = datetime(2020, 1, 1)

    for i in range(n_customers):
        state = random.choice(list(cities_by_state.keys()))
        city = random.choice(cities_by_state[state])

        # Random signup date between 2020 and 2024
        days_offset = random.randint(0, 1460)  # ~4 years
        signup_date = base_date + timedelta(days=days_offset)

        customer = {
            "customer_id": f"CUST{str(i+1).zfill(5)}",
            "customer_name": f"{random.choice(first_names)} {random.choice(last_names)}",
            "email": f"{random.choice(first_names).lower()}.{random.choice(last_names).lower()}{i}@email.com",
            "signup_date": signup_date.strftime("%Y-%m-%d"),
            "city": city,
            "state": state,
            "country": random.choice(countries)
        }
        customers.append(customer)

    return pd.DataFrame(customers)

# ============================================
# 2. GENERATE PRODUCTS
# ============================================

def generate_products():
    """Generate product catalog"""

    categories = {
        "Electronics": {
            "Laptops": 800,
            "Smartphones": 600,
            "Tablets": 400,
            "Headphones": 150,
            "Cameras": 500,
            "Smart Watches": 250
        },
        "Clothing": {
            "Men's Shirts": 40,
            "Women's Dresses": 80,
            "Jeans": 50,
            "Jackets": 120,
            "Shoes": 90,
            "Accessories": 30
        },
        "Home & Garden": {
            "Furniture": 500,
            "Bedding": 100,
            "Kitchen": 80,
            "Decor": 60,
            "Outdoor": 150,
            "Appliances": 200
        },
        "Sports": {
            "Fitness Equipment": 150,
            "Cycling": 300,
            "Camping": 100,
            "Water Sports": 120,
            "Team Sports": 80,
            "Apparel": 60
        },
        "Books": {
            "Fiction": 15,
            "Non-Fiction": 20,
            "Business": 25,
            "Self-Help": 18,
            "Biography": 22,
            "Educational": 30
        }
    }

    products = []
    product_id = 1

    for category, sub_categories in categories.items():
        for sub_category, base_price in sub_categories.items():
            # Add some price variation
            price_variation = random.uniform(0.8, 1.3)
            price = round(base_price * price_variation, 2)
            cost = round(price * random.uniform(0.4, 0.6), 2)

            product = {
                "product_id": f"PROD{str(product_id).zfill(4)}",
                "product_name": f"{sub_category} - {category} Item {random.randint(1, 100)}",
                "category": category,
                "sub_category": sub_category,
                "price": price,
                "cost": cost
            }
            products.append(product)
            product_id += 1

    return pd.DataFrame(products)

# ============================================
# 3. GENERATE ORDERS
# ============================================

def generate_orders(customers_df, products_df, n_orders=3000):
    """Generate order data"""

    orders = []
    order_id = 1

    # Date range: 2022-01-01 to 2024-12-31
    start_date = datetime(2022, 1, 1)
    end_date = datetime(2024, 12, 31)
    date_range = (end_date - start_date).days

    # Generate more orders for some customers (power law distribution)
    customer_order_counts = np.random.choice(
        range(1, 20),
        size=len(customers_df),
        p=[0.35, 0.20, 0.12, 0.10, 0.08, 0.05, 0.04, 0.03, 0.02, 0.01]
    )

    total_orders_needed = n_orders
    generated_orders = 0

    for idx, (_, customer) in enumerate(customers_df.iterrows()):
        num_orders = min(customer_order_counts[idx], 10)  # Cap at 10 orders per customer

        # Each customer has signup_date as their earliest possible order
        customer_start = datetime.strptime(customer["signup_date"], "%Y-%m-%d")
        if customer_start < start_date:
            customer_start = start_date

        for _ in range(num_orders):
            if generated_orders >= total_orders_needed:
                break

            # Random order date after signup
            days_offset = random.randint(0, date_range)
            order_date = start_date + timedelta(days=days_offset)

            # Make sure order date is after signup
            if order_date < customer_start:
                order_date = customer_start

            # Random product
            product = products_df.sample(1).iloc[0]

            # Quantity: 1-5 items
            quantity = random.choices([1, 2, 3, 4, 5], weights=[0.5, 0.25, 0.15, 0.05, 0.05])[0]

            # Discount: 0-30% (skewed towards 0)
            discount = random.choices(
                [0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3],
                weights=[0.4, 0.2, 0.15, 0.1, 0.08, 0.04, 0.03]
            )[0]

            # Shipping cost based on quantity and price
            base_shipping = 5.99
            shipping_cost = round(base_shipping + (quantity * 1.5) + (product["price"] * 0.02), 2)

            # Calculate revenue and profit
            unit_price = product["price"] * (1 - discount)
            revenue = unit_price * quantity
            total_cost = product["cost"] * quantity
            profit = revenue - total_cost - shipping_cost

            order = {
                "order_id": f"ORD{str(order_id).zfill(7)}",
                "customer_id": customer["customer_id"],
                "product_id": product["product_id"],
                "order_date": order_date.strftime("%Y-%m-%d"),
                "quantity": quantity,
                "discount": round(discount, 2),
                "shipping_cost": shipping_cost,
                "profit": round(profit, 2)
            }
            orders.append(order)
            order_id += 1
            generated_orders += 1

        if generated_orders >= total_orders_needed:
            break

    return pd.DataFrame(orders)

# ============================================
# MAIN EXECUTION
# ============================================

if __name__ == "__main__":
    print("Generating retail data...")

    # Generate data
    print("Creating customers...")
    customers_df = generate_customers(n_customers=500)

    print("Creating products...")
    products_df = generate_products()

    print("Creating orders...")
    orders_df = generate_orders(customers_df, products_df, n_orders=3000)

    # Save to CSV
    customers_df.to_csv(f"{OUTPUT_DIR}/customers.csv", index=False)
    products_df.to_csv(f"{OUTPUT_DIR}/products.csv", index=False)
    orders_df.to_csv(f"{OUTPUT_DIR}/orders.csv", index=False)

    print(f"\nData generated successfully!")
    print(f"  - Customers: {len(customers_df)}")
    print(f"  - Products: {len(products_df)}")
    print(f"  - Orders: {len(orders_df)}")
    print(f"\nFiles saved to: {OUTPUT_DIR}/")
