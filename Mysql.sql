CREATE DATABASE saas_churn_db;
USE saas_churn_db;

SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'saas_churn_db'
ORDER BY table_name, ordinal_position;

SELECT 'dim_customers' AS table_name, COUNT(*) AS row_count FROM dim_customers
UNION ALL
SELECT 'dim_plans', COUNT(*) FROM dim_plans
UNION ALL
SELECT 'fact_payments', COUNT(*) FROM fact_payments
UNION ALL
SELECT 'fact_subscriptions', COUNT(*) FROM fact_subscriptions
UNION ALL
SELECT 'fact_support', COUNT(*) FROM fact_support
UNION ALL
SELECT 'fact_usage', COUNT(*) FROM fact_usage;

SELECT
    'dim_customers (signup_date)' AS table_check,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS unique_ids,
    COUNT(*) - COUNT(DISTINCT customer_id) AS duplicate_ids,
    SUM(CASE WHEN signup_date IS NULL OR TRIM(signup_date) = '' THEN 1 ELSE 0 END) AS blank_dates,
    MIN(NULLIF(TRIM(signup_date), '')) AS sample_min_date,
    MAX(NULLIF(TRIM(signup_date), '')) AS sample_max_date
FROM dim_customers
UNION ALL
SELECT
    'dim_plans (no date)',
    COUNT(*),
    COUNT(DISTINCT plan_id),
    COUNT(*) - COUNT(DISTINCT plan_id),
    0,
    'N/A',
    'N/A'
FROM dim_plans
UNION ALL
SELECT
    'fact_subscriptions (start_date)',
    COUNT(*),
    COUNT(DISTINCT subscription_id),
    COUNT(*) - COUNT(DISTINCT subscription_id),
    SUM(CASE WHEN start_date IS NULL OR TRIM(start_date) = '' THEN 1 ELSE 0 END),
    MIN(NULLIF(TRIM(start_date), '')),
    MAX(NULLIF(TRIM(start_date), ''))
FROM fact_subscriptions
UNION ALL
SELECT
    'fact_subscriptions (end_date)',
    COUNT(*),
    COUNT(DISTINCT subscription_id),
    COUNT(*) - COUNT(DISTINCT subscription_id),
    SUM(CASE WHEN end_date IS NULL OR TRIM(end_date) = '' THEN 1 ELSE 0 END),
    MIN(NULLIF(TRIM(end_date), '')),
    MAX(NULLIF(TRIM(end_date), ''))
FROM fact_subscriptions
UNION ALL
SELECT
    'fact_payments (payment_date)',
    COUNT(*),
    COUNT(DISTINCT payment_id),
    COUNT(*) - COUNT(DISTINCT payment_id),
    SUM(CASE WHEN payment_date IS NULL OR TRIM(payment_date) = '' THEN 1 ELSE 0 END),
    MIN(NULLIF(TRIM(payment_date), '')),
    MAX(NULLIF(TRIM(payment_date), ''))
FROM fact_payments
UNION ALL
SELECT
    'fact_support (ticket_date)',
    COUNT(*),
    COUNT(DISTINCT ticket_id),
    COUNT(*) - COUNT(DISTINCT ticket_id),
    SUM(CASE WHEN ticket_date IS NULL OR TRIM(ticket_date) = '' THEN 1 ELSE 0 END),
    MIN(NULLIF(TRIM(ticket_date), '')),
    MAX(NULLIF(TRIM(ticket_date), ''))
FROM fact_support
UNION ALL
SELECT
    'fact_usage (event_date)',
    COUNT(*),
    COUNT(DISTINCT usage_id),
    COUNT(*) - COUNT(DISTINCT usage_id),
    SUM(CASE WHEN event_date IS NULL OR TRIM(event_date) = '' THEN 1 ELSE 0 END),
    MIN(NULLIF(TRIM(event_date), '')),
    MAX(NULLIF(TRIM(event_date), ''))
FROM fact_usage;

SELECT 'dim_customers.country' AS col_name, country AS raw_value, COUNT(*) AS row_count FROM dim_customers GROUP BY country
UNION ALL
SELECT 'dim_customers.segment', segment, COUNT(*) FROM dim_customers GROUP BY segment
UNION ALL
SELECT 'dim_customers.company_size', company_size, COUNT(*) FROM dim_customers GROUP BY company_size
UNION ALL
SELECT 'dim_customers.industry', industry, COUNT(*) FROM dim_customers GROUP BY industry
UNION ALL
SELECT 'dim_plans.plan_name', plan_name, COUNT(*) FROM dim_plans GROUP BY plan_name
UNION ALL
SELECT 'dim_plans.billing_cycle', billing_cycle, COUNT(*) FROM dim_plans GROUP BY billing_cycle
UNION ALL
SELECT 'fact_subscriptions.status', status, COUNT(*) FROM fact_subscriptions GROUP BY status
UNION ALL
SELECT 'fact_payments.payment_status', payment_status, COUNT(*) FROM fact_payments GROUP BY payment_status
UNION ALL
SELECT 'fact_payments.payment_method', payment_method, COUNT(*) FROM fact_payments GROUP BY payment_method
UNION ALL
SELECT 'fact_support.priority', priority, COUNT(*) FROM fact_support GROUP BY priority
UNION ALL
SELECT 'fact_support.category', category, COUNT(*) FROM fact_support GROUP BY category
UNION ALL
SELECT 'fact_support.status', status, COUNT(*) FROM fact_support GROUP BY status
UNION ALL
SELECT 'fact_usage.feature_name', feature_name, COUNT(*) FROM fact_usage GROUP BY feature_name;

SELECT
    'dim_plans.monthly_price' AS metric_col,
    MIN(monthly_price) AS min_val,
    MAX(monthly_price) AS max_val,
    SUM(CASE WHEN monthly_price IS NULL OR monthly_price < 0 THEN 1 ELSE 0 END) AS bad_or_null_rows
FROM dim_plans
UNION ALL
SELECT
    'fact_payments.amount',
    MIN(amount),
    MAX(amount),
    SUM(CASE WHEN amount IS NULL OR amount < 0 THEN 1 ELSE 0 END)
FROM fact_payments
UNION ALL
SELECT
    'fact_support.resolution_time',
    MIN(resolution_time),
    MAX(resolution_time),
    SUM(CASE WHEN resolution_time IS NULL OR resolution_time < 0 THEN 1 ELSE 0 END)
FROM fact_support
UNION ALL
SELECT
    'fact_usage.login_count',
    MIN(login_count),
    MAX(login_count),
    SUM(CASE WHEN login_count IS NULL OR login_count < 0 THEN 1 ELSE 0 END)
FROM fact_usage
UNION ALL
SELECT
    'fact_usage.session_minutes',
    MIN(session_minutes),
    MAX(session_minutes),
    SUM(CASE WHEN session_minutes IS NULL OR session_minutes < 0 THEN 1 ELSE 0 END)
FROM fact_usage;

-- Create clean tables
-- clean customers and remove 50 duplicates
CREATE TABLE clean_customers AS
WITH ranked_customers AS (
    SELECT
        TRIM(customer_id) AS customer_id,
        STR_TO_DATE(TRIM(signup_date), '%Y-%m-%d') AS signup_date,
        CASE
            WHEN LOWER(TRIM(country)) IN ('usa', 'us', 'united states') THEN 'USA'
            WHEN LOWER(TRIM(country)) IN ('ca', 'canada') THEN 'Canada'
            WHEN LOWER(TRIM(country)) IN ('uk', 'united kingdom') THEN 'UK'
            ELSE 'Unknown'
        END AS country,
        CASE
            WHEN industry IS NULL OR TRIM(industry) = '' THEN 'Unknown'
            ELSE TRIM(industry)
        END AS industry,
        CASE
            WHEN company_size IS NULL OR TRIM(company_size) = '' OR LOWER(TRIM(company_size)) = 'unknown' THEN 'Unknown'
            ELSE TRIM(company_size)
        END AS company_size,
        CASE
            WHEN LOWER(TRIM(segment)) IN ('smb', 'small business') THEN 'SMB'
            WHEN LOWER(TRIM(segment)) IN ('mid-market', 'mid') THEN 'Mid-Market'
            WHEN LOWER(TRIM(segment)) IN ('enterprise', 'ent') THEN 'Enterprise'
            ELSE 'Unknown'
        END AS segment,
        ROW_NUMBER() OVER (PARTITION BY TRIM(customer_id) ORDER BY signup_date) AS rn
    FROM dim_customers
)
SELECT customer_id, signup_date, country, industry, company_size, segment
FROM ranked_customers
WHERE rn = 1;

-- clean plans
CREATE TABLE clean_plans AS
SELECT
    TRIM(plan_id) AS plan_id,
    TRIM(plan_name) AS plan_name,
    ROUND(monthly_price, 2) AS monthly_price,
    TRIM(billing_cycle) AS billing_cycle
FROM dim_plans;

-- clean subscriptions and calculate tenure
CREATE TABLE clean_subscriptions AS
SELECT
    TRIM(subscription_id) AS subscription_id,
    TRIM(customer_id) AS customer_id,
    TRIM(plan_id) AS plan_id,
    STR_TO_DATE(TRIM(start_date), '%Y-%m-%d') AS start_date,
    CASE
        WHEN end_date IS NULL OR TRIM(end_date) = '' THEN NULL
        ELSE STR_TO_DATE(TRIM(end_date), '%Y-%m-%d')
    END AS end_date,
    CASE
        WHEN LOWER(TRIM(status)) IN ('act', 'active', 'active_plan') THEN 'Active'
        ELSE 'Churned'
    END AS status,
    CASE
        WHEN end_date IS NULL OR TRIM(end_date) = '' THEN NULL
        WHEN STR_TO_DATE(TRIM(end_date), '%Y-%m-%d') < STR_TO_DATE(TRIM(start_date), '%Y-%m-%d') THEN NULL
        ELSE DATEDIFF(STR_TO_DATE(TRIM(end_date), '%Y-%m-%d'), STR_TO_DATE(TRIM(start_date), '%Y-%m-%d'))
    END AS tenure_days
FROM fact_subscriptions;

-- clean payments and drop negative amounts
CREATE TABLE clean_payments AS
SELECT
    TRIM(payment_id) AS payment_id,
    TRIM(subscription_id) AS subscription_id,
    STR_TO_DATE(TRIM(payment_date), '%Y-%m-%d') AS payment_date,
    ROUND(amount, 2) AS amount,
    CASE
        WHEN LOWER(TRIM(payment_status)) = 'paid' THEN 'Paid'
        WHEN LOWER(TRIM(payment_status)) = 'failed' THEN 'Failed'
        ELSE 'Refunded'
    END AS payment_status,
    CASE
        WHEN UPPER(TRIM(payment_method)) = 'CREDIT_CARD' THEN 'Credit Card'
        WHEN UPPER(TRIM(payment_method)) = 'STRIPE' THEN 'Stripe'
        WHEN UPPER(TRIM(payment_method)) = 'PAYPAL' THEN 'PayPal'
        ELSE 'ACH'
    END AS payment_method
FROM fact_payments
WHERE amount > 0;

-- clean support tickets
CREATE TABLE clean_support AS
SELECT
    TRIM(ticket_id) AS ticket_id,
    TRIM(customer_id) AS customer_id,
    STR_TO_DATE(TRIM(ticket_date), '%Y-%m-%d') AS ticket_date,
    CASE
        WHEN UPPER(TRIM(priority)) = 'CRITICAL' THEN 'Critical'
        WHEN UPPER(TRIM(priority)) = 'HIGH' THEN 'High'
        WHEN UPPER(TRIM(priority)) = 'MEDIUM' THEN 'Medium'
        ELSE 'Low'
    END AS priority,
    TRIM(category) AS category,
    resolution_time,
    CASE
        WHEN LOWER(TRIM(status)) = 'open' THEN 'Open'
        WHEN LOWER(TRIM(status)) = 'resolved' THEN 'Resolved'
        ELSE 'Closed'
    END AS status
FROM fact_support;


-- clean product usage and drop negative logins
CREATE TABLE clean_usage AS
SELECT
    TRIM(usage_id) AS usage_id,
    TRIM(customer_id) AS customer_id,
    STR_TO_DATE(TRIM(event_date), '%Y-%m-%d') AS event_date,
    CASE
        WHEN feature_name IS NULL OR TRIM(feature_name) = '' THEN 'Unknown'
        WHEN LOWER(TRIM(feature_name)) = 'dashboard_view' THEN 'Dashboard View'
        WHEN LOWER(TRIM(feature_name)) = 'export_csv' THEN 'Export CSV'
        WHEN LOWER(TRIM(feature_name)) = 'billing_edit' THEN 'Billing Edit'
        WHEN LOWER(TRIM(feature_name)) = 'team_invite' THEN 'Team Invite'
        WHEN LOWER(TRIM(feature_name)) = 'api_post' THEN 'API Post'
        ELSE TRIM(feature_name)
    END AS feature_name,
    login_count,
    ROUND(session_minutes, 2) AS session_minutes
FROM fact_usage
WHERE login_count >= 0;

-- check row counts after cleaning
SELECT 'clean_customers' AS table_name, COUNT(*) AS row_count FROM clean_customers
UNION ALL
SELECT 'clean_plans', COUNT(*) FROM clean_plans
UNION ALL
SELECT 'clean_subscriptions', COUNT(*) FROM clean_subscriptions
UNION ALL
SELECT 'clean_payments', COUNT(*) FROM clean_payments
UNION ALL
SELECT 'clean_support', COUNT(*) FROM clean_support
UNION ALL
SELECT 'clean_usage', COUNT(*) FROM clean_usage;


-- Step 5: Business analysis
-- 1. overall churn rate and lost mrr
SELECT
    COUNT(*) AS total_subscriptions,
    SUM(CASE WHEN s.status = 'Active' THEN 1 ELSE 0 END) AS active_subs,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_subs,
    ROUND(100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(p.monthly_price), 2) AS total_mrr,
    ROUND(SUM(CASE WHEN s.status = 'Active' THEN p.monthly_price ELSE 0 END), 2) AS active_mrr,
    ROUND(SUM(CASE WHEN s.status = 'Churned' THEN p.monthly_price ELSE 0 END), 2) AS lost_mrr,
    ROUND(AVG(s.tenure_days), 1) AS avg_tenure_days
FROM clean_subscriptions s
JOIN clean_plans p ON s.plan_id = p.plan_id;

-- 2. churn and lost mrr by plan and segment
SELECT
    p.plan_name,
    c.segment,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN s.status = 'Churned' THEN p.monthly_price ELSE 0 END), 2) AS lost_mrr
FROM clean_subscriptions s
JOIN clean_plans p ON s.plan_id = p.plan_id
JOIN clean_customers c ON s.customer_id = c.customer_id
GROUP BY p.plan_name, c.segment
ORDER BY lost_mrr DESC;

-- 3. churn by country
SELECT
    c.country,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN s.status = 'Churned' THEN p.monthly_price ELSE 0 END), 2) AS lost_mrr
FROM clean_subscriptions s
JOIN clean_customers c ON s.customer_id = c.customer_id
JOIN clean_plans p ON s.plan_id = p.plan_id
GROUP BY c.country
ORDER BY churn_rate_pct DESC;

-- 4. churn by industry
SELECT
    c.industry,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(100.0 * SUM(CASE WHEN s.status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate_pct,
    ROUND(SUM(CASE WHEN s.status = 'Churned' THEN p.monthly_price ELSE 0 END), 2) AS lost_mrr
FROM clean_subscriptions s
JOIN clean_customers c ON s.customer_id = c.customer_id
JOIN clean_plans p ON s.plan_id = p.plan_id
GROUP BY c.industry
ORDER BY churn_rate_pct DESC;

-- 5. compare active vs churned customers (usage, support, failed payments)
WITH usage_stats AS (
    SELECT
        customer_id,
        COUNT(*) AS usage_events,
        SUM(login_count) AS total_logins,
        AVG(session_minutes) AS avg_session_mins
    FROM clean_usage
    GROUP BY customer_id
),
support_stats AS (
    SELECT
        customer_id,
        COUNT(*) AS total_tickets,
        AVG(resolution_time) AS avg_resolution_hrs
    FROM clean_support
    GROUP BY customer_id
),
payment_stats AS (
    SELECT
        subscription_id,
        SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failed_payments,
        SUM(CASE WHEN payment_status = 'Refunded' THEN 1 ELSE 0 END) AS refunded_payments
    FROM clean_payments
    GROUP BY subscription_id
)
SELECT
    s.status,
    COUNT(*) AS customers,
    ROUND(AVG(COALESCE(u.usage_events, 0)), 1) AS avg_usage_events,
    ROUND(AVG(COALESCE(u.total_logins, 0)), 1) AS avg_total_logins,
    ROUND(AVG(u.avg_session_mins), 1) AS avg_session_mins,
    ROUND(AVG(COALESCE(sup.total_tickets, 0)), 2) AS avg_tickets,
    ROUND(AVG(sup.avg_resolution_hrs), 1) AS avg_resolution_hrs,
    ROUND(100.0 * AVG(CASE WHEN COALESCE(pay.failed_payments, 0) > 0 THEN 1 ELSE 0 END), 1) AS pct_failed_payment,
    ROUND(100.0 * AVG(CASE WHEN COALESCE(pay.refunded_payments, 0) > 0 THEN 1 ELSE 0 END), 1) AS pct_refunded
FROM clean_subscriptions s
LEFT JOIN usage_stats u ON s.customer_id = u.customer_id
LEFT JOIN support_stats sup ON s.customer_id = sup.customer_id
LEFT JOIN payment_stats pay ON s.subscription_id = pay.subscription_id
GROUP BY s.status;


-- Step 6: Create master view for Power BI
CREATE OR REPLACE VIEW customer_churn_summary AS
WITH usage_stats AS (
    SELECT
        customer_id,
        COUNT(*) AS usage_events,
        SUM(login_count) AS total_logins,
        ROUND(AVG(session_minutes), 1) AS avg_session_mins
    FROM clean_usage
    GROUP BY customer_id
),
support_stats AS (
    SELECT
        customer_id,
        COUNT(*) AS total_tickets,
        SUM(CASE WHEN status = 'Open' THEN 1 ELSE 0 END) AS open_tickets,
        ROUND(AVG(resolution_time), 1) AS avg_resolution_hrs
    FROM clean_support
    GROUP BY customer_id
),
payment_stats AS (
    SELECT
        subscription_id,
        COUNT(*) AS total_payments,
        SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failed_payments,
        SUM(CASE WHEN payment_status = 'Refunded' THEN 1 ELSE 0 END) AS refunded_payments,
        ROUND(SUM(CASE WHEN payment_status = 'Paid' THEN amount ELSE 0 END), 2) AS total_paid
    FROM clean_payments
    GROUP BY subscription_id
),
customer_data AS (
    SELECT
        s.subscription_id,
        s.customer_id,
        c.signup_date,
        c.country,
        c.industry,
        c.company_size,
        c.segment,
        p.plan_name,
        p.billing_cycle,
        p.monthly_price,
        s.start_date,
        s.end_date,
        s.status,
        s.tenure_days,
        COALESCE(u.usage_events, 0) AS usage_events,
        COALESCE(u.total_logins, 0) AS total_logins,
        COALESCE(u.avg_session_mins, 0) AS avg_session_mins,
        COALESCE(sup.total_tickets, 0) AS total_tickets,
        COALESCE(sup.open_tickets, 0) AS open_tickets,
        sup.avg_resolution_hrs,
        COALESCE(pay.total_payments, 0) AS total_payments,
        COALESCE(pay.failed_payments, 0) AS failed_payments,
        COALESCE(pay.refunded_payments, 0) AS refunded_payments,
        COALESCE(pay.total_paid, 0) AS total_paid,
        (CASE WHEN COALESCE(pay.failed_payments, 0) > 0 THEN 1 ELSE 0 END) +
        (CASE WHEN COALESCE(sup.open_tickets, 0) > 0 THEN 1 ELSE 0 END) +
        (CASE WHEN COALESCE(u.usage_events, 0) < 15 THEN 1 ELSE 0 END) AS risk_score
    FROM clean_subscriptions s
    JOIN clean_customers c ON s.customer_id = c.customer_id
    JOIN clean_plans p ON s.plan_id = p.plan_id
    LEFT JOIN usage_stats u ON s.customer_id = u.customer_id
    LEFT JOIN support_stats sup ON s.customer_id = sup.customer_id
    LEFT JOIN payment_stats pay ON s.subscription_id = pay.subscription_id
)
SELECT
    *,
    CASE
        WHEN status = 'Churned' THEN 'Churned'
        WHEN risk_score >= 2 THEN 'High Risk'
        WHEN risk_score = 1 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_tier
FROM customer_data;

-- check active customers and mrr at risk
SELECT
    risk_tier,
    COUNT(*) AS active_customers,
    ROUND(SUM(monthly_price), 2) AS mrr_at_risk
FROM customer_churn_summary
WHERE status = 'Active'
GROUP BY risk_tier
ORDER BY mrr_at_risk DESC;