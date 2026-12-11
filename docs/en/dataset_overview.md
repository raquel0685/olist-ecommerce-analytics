# Dataset Overview

This project uses the Brazilian E-Commerce Public Dataset by Olist, available on Kaggle.

The dataset contains information from approximately 100,000 e-commerce orders made between 2016 and 2018 across multiple marketplaces in Brazil.

The data includes:
- customer information
- orders
- products
- sellers
- payments
- reviews
- geolocation data
- delivery information

# Dataset Characteristics

- Relational dataset
- Multiple interconnected tables
- Real-world transactional structure
- Suitable for SQL analysis and business intelligence projects

# Main Tables

## orders
Contains order lifecycle information, including:
- order status
- purchase timestamps
- delivery dates
- estimated delivery dates

## order_items
Contains item-level order information:
- products
- sellers
- prices
- freight values

## customers
Customer location and identification information.

## products
Product metadata and category information.

## sellers
Seller location and identification information.

## order_payments
Payment methods and installment information.

## order_reviews
Customer review scores and comments.

# Analytical Potential

The dataset enables analysis related to:
- sales performance
- logistics efficiency
- customer satisfaction
- seller performance
- regional analysis
- delivery operations
- payment behavior

# Limitations

- Data is limited to the available Olist sample
- No true customer lifetime history beyond the dataset period
- Some missing values exist in delivery and review fields
- Product category names require translation