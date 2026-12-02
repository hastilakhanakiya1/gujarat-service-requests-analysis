-- 03_analysis.sql
-- Reporting period: 2026-01-05 to 2026-03-01 (8 weeks). Status is as of period end.

-- 1. Weekly volume and requests still unresolved at period end
SELECT (created_at_ist::date - DATE '2026-01-05') / 7 + 1                    AS week_no,
       COUNT(*)                                                              AS requests,
       COUNT(*) FILTER (WHERE status_at_period_end <> 'Closed')              AS unresolved
FROM service_requests
GROUP BY week_no
ORDER BY week_no;

-- 2. Backlog and resolution time by category, ranked by backlog
WITH by_category AS (
    SELECT service_category,
           COUNT(*)                                                          AS requests,
           COUNT(*) FILTER (WHERE status_at_period_end <> 'Closed')          AS unresolved,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY resolution_hours)     AS median_resolution_hrs
    FROM service_requests
    GROUP BY service_category
)
SELECT service_category,
       requests,
       unresolved,
       ROUND(100.0 * unresolved / requests, 1)                               AS unresolved_pct,
       ROUND(median_resolution_hrs::numeric, 1)                              AS median_resolution_hrs,
       RANK() OVER (ORDER BY unresolved DESC)                                AS backlog_rank
FROM by_category
ORDER BY backlog_rank;

-- 3. City comparison
SELECT city,
       COUNT(*)                                                              AS requests,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status_at_period_end <> 'Closed') / COUNT(*), 1) AS unresolved_pct,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY resolution_hours))::numeric, 1)   AS median_resolution_hrs
FROM service_requests
GROUP BY city
ORDER BY unresolved_pct DESC;

-- 4. Share of closed requests resolved within 72 hours
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE resolution_hours <= 72) / COUNT(*), 1) AS pct_closed_within_72h
FROM service_requests
WHERE status_at_period_end = 'Closed';

-- 5. Aging of unresolved requests at period end
SELECT service_category,
       COUNT(*)                                                                         AS unresolved,
       COUNT(*) FILTER (WHERE TIMESTAMP '2026-03-01 23:59:59' - created_at_ist > INTERVAL '14 days') AS older_than_14_days,
       PERCENTILE_CONT(0.5) WITHIN GROUP (
           ORDER BY EXTRACT(DAY FROM TIMESTAMP '2026-03-01 23:59:59' - created_at_ist)) AS median_age_days
FROM service_requests
WHERE status_at_period_end <> 'Closed'
GROUP BY service_category
ORDER BY older_than_14_days DESC;

-- 6. Week-over-week change in volume (window function)
WITH weekly AS (
    SELECT (created_at_ist::date - DATE '2026-01-05') / 7 + 1 AS week_no, COUNT(*) AS requests
    FROM service_requests GROUP BY week_no
)
SELECT week_no, requests,
       requests - LAG(requests) OVER (ORDER BY week_no) AS change_vs_prior_week
FROM weekly
ORDER BY week_no;
