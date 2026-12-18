-- =====================================================================
-- India Digital Payments (PhonePe Pulse) Analytics — MySQL 8.0+ Script
-- Author: Nitin Singh (github.com/EDESKNITIN)
-- Source: https://github.com/PhonePe/pulse (2018-Q1 to 2026-Q3)
-- Note: For SQLite compatibility, replace CONCAT('Q', quarter) / POWER.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS upi_pulse_analytics;
USE upi_pulse_analytics;

-- -------------------------
-- 1. STAR SCHEMA DDL
-- -------------------------
CREATE TABLE IF NOT EXISTS dim_state (
    state_id INT PRIMARY KEY,
    state VARCHAR(60) NOT NULL UNIQUE,
    region VARCHAR(20) NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_date (
    date_key INT PRIMARY KEY,
    year INT NOT NULL,
    quarter TINYINT NOT NULL,
    year_quarter CHAR(7) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS fact_district_transactions (
    state VARCHAR(60) NOT NULL,
    region VARCHAR(20) NOT NULL,
    district VARCHAR(80) NOT NULL,
    year INT NOT NULL,
    quarter TINYINT NOT NULL,
    year_quarter CHAR(7) NOT NULL,
    txn_count BIGINT NOT NULL,
    txn_amount_inr DECIMAL(20, 2) NOT NULL,
    avg_ticket_inr DECIMAL(12, 2),
    txn_amount_cr DECIMAL(16, 2)
);

CREATE TABLE IF NOT EXISTS fact_state_category_volume (
    state VARCHAR(60) NOT NULL,
    region VARCHAR(20) NOT NULL,
    year INT NOT NULL,
    quarter TINYINT NOT NULL,
    year_quarter CHAR(7) NOT NULL,
    category VARCHAR(30) NOT NULL,
    txn_count BIGINT NOT NULL
);

CREATE TABLE IF NOT EXISTS fact_state_users (
    state VARCHAR(60) NOT NULL,
    region VARCHAR(20) NOT NULL,
    year INT NOT NULL,
    quarter TINYINT NOT NULL,
    year_quarter CHAR(7) NOT NULL,
    registered_users BIGINT NOT NULL
);

-- -------------------------
-- 2. ANALYTICAL QUERIES (12)
-- -------------------------

-- Q1: Executive KPI Totals (2018-Q1 to 2026-Q3)
SELECT
    MIN(year_quarter) AS start_q,
    MAX(year_quarter) AS end_q,
    COUNT(DISTINCT state) AS states_uts,
    COUNT(DISTINCT district) AS districts,
    COUNT(DISTINCT year_quarter) AS quarters,
    ROUND(SUM(txn_count) / 1e9, 2) AS total_txns_bn,
    ROUND(SUM(txn_amount_inr) / 1e12, 2) AS total_val_tn_inr,
    ROUND(SUM(txn_amount_inr) / SUM(txn_count), 2) AS avg_ticket_inr
FROM fact_district_transactions;

-- Q2: Annual Volume, Value, Ticket Size & YoY Growth (LAG Window Function)
WITH yearly AS (
    SELECT
        year,
        COUNT(DISTINCT quarter) AS quarters,
        SUM(txn_count) AS txns,
        SUM(txn_amount_inr) AS val_inr,
        ROUND(SUM(txn_amount_inr) / SUM(txn_count), 2) AS avg_ticket_inr
    FROM fact_district_transactions
    GROUP BY year
)
SELECT
    year,
    quarters,
    ROUND(txns / 1e9, 2) AS txns_bn,
    ROUND(val_inr / 1e12, 2) AS val_tn_inr,
    avg_ticket_inr,
    ROUND((txns - LAG(txns) OVER (ORDER BY year)) * 100.0 / LAG(txns) OVER (ORDER BY year), 1) AS yoy_vol_pct,
    ROUND((val_inr - LAG(val_inr) OVER (ORDER BY year)) * 100.0 / LAG(val_inr) OVER (ORDER BY year), 1) AS yoy_val_pct
FROM yearly
ORDER BY year;

-- Q3: All-Time Category Volume Mix (CTE + Cross Join)
WITH cat AS (
    SELECT category, SUM(txn_count) AS txns
    FROM fact_state_category_volume
    GROUP BY category
),
tot AS (SELECT SUM(txns) AS total_txns FROM cat)
SELECT
    c.category,
    ROUND(c.txns / 1e9, 2) AS txns_bn,
    ROUND(c.txns * 100.0 / t.total_txns, 2) AS vol_share_pct
FROM cat c CROSS JOIN tot t
ORDER BY c.txns DESC;

-- Q4: Annual Category Shift — Retail vs. P2P vs. Utility (Conditional Aggregation)
SELECT
    year,
    ROUND(SUM(CASE WHEN category = 'Retail' THEN txn_count ELSE 0 END) * 100.0 / SUM(txn_count), 1) AS retail_pct,
    ROUND(SUM(CASE WHEN category = 'P2P' THEN txn_count ELSE 0 END) * 100.0 / SUM(txn_count), 1) AS p2p_pct,
    ROUND(SUM(CASE WHEN category = 'Utility' THEN txn_count ELSE 0 END) * 100.0 / SUM(txn_count), 1) AS utility_pct
FROM fact_state_category_volume
GROUP BY year
ORDER BY year;

-- Q5: Top 10 States by Cumulative Transaction Volume (RANK Window Function)
SELECT
    RANK() OVER (ORDER BY SUM(txn_count) DESC) AS rnk,
    state,
    region,
    ROUND(SUM(txn_count) / 1e9, 2) AS txns_bn,
    ROUND(SUM(txn_amount_inr) / 1e12, 2) AS val_tn_inr,
    ROUND(SUM(txn_amount_inr) / SUM(txn_count), 0) AS avg_ticket_inr,
    ROUND(SUM(txn_count) * 100.0 / (SELECT SUM(txn_count) FROM fact_district_transactions), 2) AS vol_share_pct
FROM fact_district_transactions
GROUP BY state, region
ORDER BY rnk
LIMIT 10;

-- Q6: Regional Performance Breakdown (Full Year 2025)
SELECT
    region,
    COUNT(DISTINCT state) AS states_count,
    ROUND(SUM(txn_count) / 1e9, 2) AS txns_bn,
    ROUND(SUM(txn_amount_inr) / 1e12, 2) AS val_tn_inr,
    ROUND(SUM(txn_amount_inr) / SUM(txn_count), 0) AS avg_ticket_inr
FROM fact_district_transactions
WHERE year = 2025
GROUP BY region
ORDER BY txns_bn DESC;

-- Q7: Top 10 Districts Nationally in 2025 (DENSE_RANK)
SELECT
    DENSE_RANK() OVER (ORDER BY SUM(txn_count) DESC) AS rnk,
    district,
    state,
    ROUND(SUM(txn_count) / 1e9, 2) AS txns_bn,
    ROUND(SUM(txn_amount_inr) / 1e9, 2) AS val_bn_inr,
    ROUND(SUM(txn_amount_inr) / SUM(txn_count), 0) AS avg_ticket_inr
FROM fact_district_transactions
WHERE year = 2025
GROUP BY district, state
ORDER BY rnk
LIMIT 10;

-- Q8: Fastest-Growing States by 4-Year CAGR (2021–2025, >10M base volume)
WITH yr_bounds AS (
    SELECT
        state,
        SUM(CASE WHEN year = 2021 THEN txn_count ELSE 0 END) AS vol_2021,
        SUM(CASE WHEN year = 2025 THEN txn_count ELSE 0 END) AS vol_2025
    FROM fact_district_transactions
    WHERE year IN (2021, 2025)
    GROUP BY state
    HAVING vol_2021 > 10000000
)
SELECT
    state,
    ROUND(vol_2021 / 1e6, 1) AS vol_2021_mn,
    ROUND(vol_2025 / 1e6, 1) AS vol_2025_mn,
    ROUND(vol_2025 * 1.0 / vol_2021, 2) AS multiple_4yr,
    ROUND((POWER(vol_2025 * 1.0 / vol_2021, 0.25) - 1) * 100, 1) AS cagr_21_25_pct
FROM yr_bounds
ORDER BY cagr_21_25_pct DESC
LIMIT 10;

-- Q9: Pareto State Concentration (Running Total Share)
WITH st AS (
    SELECT state, SUM(txn_count) AS txns
    FROM fact_district_transactions
    GROUP BY state
),
ranked AS (
    SELECT
        state,
        txns,
        SUM(txns) OVER () AS grand_total,
        SUM(txns) OVER (ORDER BY txns DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_txns,
        ROW_NUMBER() OVER (ORDER BY txns DESC) AS state_rank
    FROM st
)
SELECT
    state_rank,
    state,
    ROUND(txns * 100.0 / grand_total, 2) AS share_pct,
    ROUND(running_txns * 100.0 / grand_total, 2) AS cumulative_share_pct
FROM ranked
WHERE state_rank <= 10
ORDER BY state_rank;

-- Q10: Delhi NCR District Benchmark (2025)
-- Note: PhonePe Pulse spells Noida's district without a space: 'Gautambuddha Nagar'
SELECT
    state,
    district,
    ROUND(SUM(txn_count) / 1e6, 1) AS txns_mn,
    ROUND(SUM(txn_amount_inr) / 1e9, 2) AS val_bn_inr,
    ROUND(SUM(txn_amount_inr) / SUM(txn_count), 0) AS avg_ticket_inr
FROM fact_district_transactions
WHERE year = 2025
  AND (
      state = 'Delhi'
      OR (state = 'Haryana' AND district IN ('Gurugram', 'Faridabad'))
      OR (state = 'Uttar Pradesh' AND district IN ('Gautambuddha Nagar', 'Ghaziabad'))
  )
GROUP BY state, district
ORDER BY txns_mn DESC
LIMIT 10;

-- Q11: Quarterly Seasonality Index (2019–2025 Full Years)
WITH q_tot AS (
    SELECT year, quarter, SUM(txn_count) AS q_txns
    FROM fact_district_transactions
    WHERE year BETWEEN 2019 AND 2025
    GROUP BY year, quarter
),
q_share AS (
    SELECT
        year, quarter, q_txns,
        q_txns * 100.0 / SUM(q_txns) OVER (PARTITION BY year) AS pct_of_year
    FROM q_tot
)
SELECT
    CONCAT('Q', quarter) AS quarter_label,
    ROUND(AVG(pct_of_year), 2) AS avg_annual_share_pct,
    ROUND(AVG(pct_of_year) / 25.0, 3) AS seasonal_index
FROM q_share
GROUP BY quarter
ORDER BY quarter;

-- Q12: Transactions per Registered User — Adoption Intensity (2025, >=5M Users)
WITH st_vol AS (
    SELECT state, SUM(txn_count) AS annual_txns, SUM(txn_amount_inr) AS annual_val
    FROM fact_district_transactions
    WHERE year = 2025
    GROUP BY state
),
st_usr AS (
    SELECT state, MAX(registered_users) AS reg_users
    FROM fact_state_users
    WHERE year = 2025
    GROUP BY state
)
SELECT
    v.state,
    ROUND(u.reg_users / 1e6, 2) AS reg_users_mn,
    ROUND(v.annual_txns / 1e9, 2) AS annual_txns_bn,
    ROUND(v.annual_txns * 1.0 / u.reg_users, 1) AS txns_per_user_yr,
    ROUND(v.annual_val * 1.0 / u.reg_users, 0) AS val_per_user_inr
FROM st_vol v
JOIN st_usr u ON v.state = u.state
WHERE u.reg_users >= 5000000
ORDER BY txns_per_user_yr DESC
LIMIT 10;
