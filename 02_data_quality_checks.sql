-- 02_data_quality_checks.sql
-- Each check returns the number of exceptions. 0 = passed.

SELECT 'Duplicate request IDs' AS check_name,
       COUNT(*) - COUNT(DISTINCT request_id) AS exceptions
FROM service_requests
UNION ALL
SELECT 'Closed requests missing a closure date',
       COUNT(*) FILTER (WHERE status_at_period_end = 'Closed' AND closed_at_ist IS NULL)
FROM service_requests
UNION ALL
SELECT 'Open / in-progress requests with a closure date',
       COUNT(*) FILTER (WHERE status_at_period_end <> 'Closed' AND closed_at_ist IS NOT NULL)
FROM service_requests
UNION ALL
SELECT 'Closure date before creation date',
       COUNT(*) FILTER (WHERE closed_at_ist < created_at_ist)
FROM service_requests
UNION ALL
SELECT 'Resolution hours not matching timestamps',
       COUNT(*) FILTER (
           WHERE closed_at_ist IS NOT NULL
             AND ABS(EXTRACT(EPOCH FROM (closed_at_ist - created_at_ist)) / 3600 - resolution_hours) > 0.01)
FROM service_requests
UNION ALL
SELECT 'Unexpected status values',
       COUNT(*) FILTER (WHERE status_at_period_end NOT IN ('Closed', 'Open', 'In progress'))
FROM service_requests;
