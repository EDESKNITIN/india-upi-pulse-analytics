# India Digital Payments & Cash Displacement Analytics (PhonePe Pulse, 2018–2026)

An end-to-end Data Analytics portfolio project analyzing **477.81 billion real UPI transactions worth ₹632.39 trillion** across **36 states/UTs and 787 districts** (2018-Q1 to 2026-Q3) from the official [PhonePe Pulse](https://github.com/PhonePe/pulse) open repository.

## Business Problem & Objectives

Digital payment volumes in India have grown rapidly, yet merchant penetration, ticket sizes, and user intensity vary widely by state. This project answers:

1. How fast are UPI transaction volumes and values growing—and what is happening to average ticket size?

2. How is consumer usage shifting between **Retail**, **P2P**, and **Utility** payments?

3. Where is volume concentrated (Pareto), and which states represent the fastest-growing frontier?

4. How does the **Delhi NCR** corridor benchmark against top national districts?

## Key Verified Findings

| Metric | Value (2018-Q1 to 2026-Q3) | 
| ----- | ----- | 
| Total Fact Rows Cleaned | **32,444 rows** (0 nulls, 0 duplicates) | 
| Cumulative Volume / Value | **477.81 Bn txns** / **₹632.39 Tn** | 
| Full-Year Growth (2018 → 2025) | **1.11B → 128.54B txns** (115×) | 
| Average Ticket Size Trend | Peaked **₹1,827** (2020) → **₹1,209** (2025) | 
| Retail Volume Share | **43.1%** (2021) → **61.9%** (2025) → **63.6%** (2026 Q1–Q3) | 
| Top 5 States Share (Pareto) | **53.23%** (Top 10 = **79.35%**) | 
| Fastest-Growing State (2021–2025 CAGR) | **Assam (101.7%)**, J&K (95.2%), Bihar (81.4%) | 
| Peak Quarter Seasonality | **Q4 = 31.19%** of annual volume (**1.248×** index) | 
| Delhi NCR Top Districts (2025) | **Gautambuddha Nagar (1.46B, ₹791 avg)** & **Gurugram (1.39B, ₹848 avg)** | 

## Visual Insights (Screenshots)

| Volume vs. Ticket Size | Category Mix Shift | 
| ----- | ----- | 
|  |  | 

| Top 10 States (Volume) | Fastest-Growing States (CAGR) | 
| ----- | ----- | 
|  |  | 

## Repository Structure

```
├── notebooks/
│   └── India_UPI_Pulse_Analysis.ipynb     # End-to-end Python, SQL & insights notebook
├── sql/
│   └── upi_pulse_analysis.sql             # Star-schema DDL + 12 MySQL 8.0 queries
├── charts/                                # 4 publication-grade EDA charts (PNG)
├── reports/
│   └── UPI_Pulse_Analytics_Report.pdf     # Executive 4-page PDF report
├── data/clean/                            # Cleaned star-schema CSVs (generated locally)
├── requirements.txt
├── .gitignore
└── README.md

```

## Schema Discovery & Data Quality Note

During ingestion of the live 2026 `PhonePe/pulse` release, three real-world schema updates were identified and handled:

* `aggregated/transaction` omits INR `amount` (count-only), so all monetary KPIs are sourced from `map/transaction/hover` (27,405 district-quarter rows).

* `aggregated/user` uses `registeredCount` (renamed from `registeredUsers`) and omits `usersByDevice`.

* Noida's district is formatted without a space as `Gautambuddha Nagar`.

## How to Reproduce

```
git clone https://github.com/EDESKNITIN/india-upi-pulse-analytics.git
cd india-upi-pulse-analytics
pip install -r requirements.txt
git clone --depth 1 https://github.com/PhonePe/pulse.git data/raw/pulse
jupyter notebook notebooks/India_UPI_Pulse_Analysis.ipynb

```

## Author

**Nitin Singh** — MCA Graduate | Data Analyst (Python, SQL, Power BI, Excel)

GitHub: [github.com/EDESKNITIN](https://www.google.com/search?q=https%3A%2F%2Fgithub.com%2FEDESKNITIN)