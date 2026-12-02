# Gujarat Service Requests Analysis (Synthetic Data)

An end-to-end SQL and Python analysis of 1,500 public service requests across 5 Gujarat cities over 8 weeks (Jan 5 – Mar 1, 2026). The goal: validate the data, then find where the backlog sits, which categories resolve slowest, and how cities compare.

> **Data note:** All records are synthetic and were generated for this portfolio project. They do not describe any real city, agency, or person.

## Dataset
- **1,500 requests** · **7 service categories** · **5 cities** (Ahmedabad, Surat, Vadodara, Rajkot, Gandhinagar) · **16 localities**
- Fields: request ID, created / closed timestamps (IST), status at period end, category, locality, city, resolution hours

## Tools
PostgreSQL (CTEs, window functions, `FILTER`, `PERCENTILE_CONT`) · Python (pandas, matplotlib) · Power BI-ready CSV outputs

## Data quality checks
Six validation checks ran before any reporting: duplicate IDs, closed requests missing a closure date, open requests with a closure date, closure before creation, resolution hours that don't match the timestamps, and unexpected status values. **All six returned 0 exceptions**, so the full dataset was used.

## Key findings
1. **208 requests (13.9%) were unresolved at period end.** 111 of them were created in the final week, so most of the backlog is recent; the other 97 had been open longer.
2. **Road maintenance is the main bottleneck.** It has the most requests (348), the largest backlog (55), and the slowest median resolution (122.5 hrs vs. 84.9 hrs overall).
3. **Only 42.2% of closed requests were resolved within 72 hours** (median 84.9 hrs).
4. **73 unresolved requests were older than 14 days.** Public park maintenance has the oldest backlog (median age 26 days) despite low volume.
5. **Surat had the highest unresolved rate (17.3%)**; Vadodara had the lowest unresolved rate (11.0%) but the slowest median resolution (93.3 hrs).

## Recommendations
- Prioritize road maintenance capacity; it drives both volume and delay.
- Add an aging alert for requests open more than 14 days, starting with public park maintenance.
- Review Surat's closure process to understand its higher unresolved rate.

## Charts
![Backlog by category](outputs/backlog_by_category.png)
![Weekly volume](outputs/weekly_volume.png)

## Repository structure
```
data/service_requests_synthetic.csv   Raw synthetic data
sql/01_create_and_load.sql            Table creation and CSV load
sql/02_data_quality_checks.sql        Six validation checks
sql/03_analysis.sql                   Weekly trend, category backlog, city comparison, aging, week-over-week change
python/analysis.py                    Reproduces findings in pandas, exports summary tables and charts
outputs/                              Summary CSVs (Power BI-ready) and charts
```

## How to run
```bash
psql -d <your_db> -f sql/01_create_and_load.sql
psql -d <your_db> -f sql/02_data_quality_checks.sql
psql -d <your_db> -f sql/03_analysis.sql

pip install -r requirements.txt
python python/analysis.py
```

## Limitations
Synthetic data; status is a snapshot at period end, so requests created in the final week naturally look unresolved.
