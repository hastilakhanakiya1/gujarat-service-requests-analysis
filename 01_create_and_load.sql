-- 01_create_and_load.sql
-- Creates the service_requests table and loads the synthetic CSV (PostgreSQL).
-- Run from the repo root:  psql -d <your_db> -f sql/01_create_and_load.sql

DROP TABLE IF EXISTS service_requests;

CREATE TABLE service_requests (
    request_id            VARCHAR(20) PRIMARY KEY,
    created_at_ist        TIMESTAMP   NOT NULL,
    closed_at_ist         TIMESTAMP,
    status_at_period_end  VARCHAR(20) NOT NULL,
    service_category      VARCHAR(50) NOT NULL,
    locality              VARCHAR(50),
    city                  VARCHAR(50),
    state                 VARCHAR(50),
    country               VARCHAR(50),
    resolution_hours      NUMERIC(8,2),
    data_origin           VARCHAR(50)
);

\copy service_requests FROM 'data/service_requests_synthetic.csv' WITH (FORMAT csv, HEADER true);

SELECT COUNT(*) AS rows_loaded FROM service_requests;
