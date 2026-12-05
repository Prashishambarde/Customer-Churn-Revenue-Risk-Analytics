# Customer Churn & Revenue Risk Analysis (MySQL & Power BI) 

## About the Project
In this project, I analyzed B2B SaaS customer data to understand why customers are churning, how much monthly recurring revenue (MRR) is being lost, and which active customers are most likely to leave next.

The dataset has 6 tables (`dim_customers`, `dim_plans`, `fact_subscriptions`, `fact_payments`, `fact_support`, and `fact_usage`) covering 1,500 customers. I used MySQL for cleaning and analysis, and then built a 2-page Power BI dashboard on top of the final view.

## Tools Used
- MySQL (data cleaning, joins, CTEs, window functions, and views)
- Power BI & DAX (KPI cards, charts, slicers, and watchlist table)

## What I Did in SQL
- Checked all 6 tables for duplicates, missing values, and invalid numbers.
- Removed 50 duplicate rows from `dim_customers` using `ROW_NUMBER()`.
- Fixed inconsistent text values in country, segment, subscription status, payment method, and feature name.
- Dropped invalid rows with negative payment amounts and negative login counts.
- Calculated `tenure_days` for churned accounts and joined everything into one view called `customer_churn_summary`.
- Created a simple `risk_score` (0 to 3) for active customers based on 3 signals: failed payments, open support tickets, and low usage (less than 15 events). Customers with score 2 or 3 are tagged as High Risk.

## Main Findings
- Out of 1,500 customers, 457 churned (30.47% churn rate). Active MRR is $186K and Lost MRR is $80K. Average tenure before churning is 133.3 days.
- The Enterprise plan ($499/month) makes up 73% of total Lost MRR, mostly from Mid-Market and SMB customers.
- Among industries, SaaS has the highest churn rate at 34.94%.
- By country, USA ($25.5K) and Canada ($21.4K) have the highest Lost MRR.
- Churned customers raised 20% more support tickets on average than active customers (0.59 vs 0.49). Monthly churn peaked in September 2025.
- Right now, 287 active customers fall in the High Risk tier, which puts $53K (28.4% of Active MRR) at risk.

## Dashboard Screenshots

### Page 1 - Executive Overview
![Executive Overview](Page1_overview.png)

### Page 2 - Retention Watchlist
![Retention Watchlist](Page2_watchlist.png)

## Suggestions
- The support and retention team should first contact High Risk Enterprise ($499) accounts that have failed payments or low usage.
- Add automatic payment retries and reminder emails for customers with failed payments so they don't churn due to billing issues.
- Check in with low-usage customers around day 60 to 90, since most churn happens around 133 days.

## Files
- `Mysql.sql` - SQL queries for profiling, cleaning, analysis, and the final view
- `Customer_churn_summary.csv` - Exported summary table from MySQL
- `SaaS_Churn_Dashboard.pbix` - Power BI dashboard file
- `SaaS_Churn_Dashboard.pdf` - PDF version of the dashboard
- `Page1_overview.png` and `Page2_watchlist.png` - Screenshots of both pages
