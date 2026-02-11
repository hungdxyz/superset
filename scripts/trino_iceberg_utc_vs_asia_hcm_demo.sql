-- Demo: Store timestamps in UTC (Iceberg/Trino), process in Asia/Ho_Chi_Minh.
-- Assumptions:
-- - You have an Iceberg catalog configured in Trino (change `iceberg` if yours differs).
-- - Replace schema/table names as needed.
--
-- Run this whole script in Trino CLI / your SQL runner.

-- ===== 0) Choose catalog + schema =====
-- Change `iceberg` to your catalog name (e.g. lakehouse, prod_iceberg, etc.)
CREATE SCHEMA IF NOT EXISTS iceberg.demo_tz;

-- Optional: keep the session time zone explicit while running the demo.
-- We will INSERT data using UTC, then show processing in Asia/Ho_Chi_Minh.
SET SESSION time_zone = 'UTC';

-- ===== 1) Source table: store event timestamps as UTC =====
DROP TABLE IF EXISTS iceberg.demo_tz.events_src_utc;

CREATE TABLE iceberg.demo_tz.events_src_utc (
  event_id        VARCHAR,
  user_id         VARCHAR,
  event_name      VARCHAR,
  -- Use TIMESTAMP WITH TIME ZONE so the value is an absolute instant.
  -- We will insert values with trailing 'Z' (UTC).
  event_ts_utc    TIMESTAMP(3) WITH TIME ZONE,
  ingest_ts_utc   TIMESTAMP(3) WITH TIME ZONE,
  payload         JSON
)
WITH (
  format = 'PARQUET'
);

-- ===== 2) Fake data (UTC) =====
-- These rows intentionally straddle "local midnight" in Asia/Ho_Chi_Minh (+07:00)
-- so you can see date shifts when processing in HCM.
INSERT INTO iceberg.demo_tz.events_src_utc (event_id, user_id, event_name, event_ts_utc, ingest_ts_utc, payload)
VALUES
  (
    'e001',
    'u01',
    'page_view',
    from_iso8601_timestamp('2026-02-10T16:50:00.000Z'),
    from_iso8601_timestamp('2026-02-10T16:50:05.000Z'),
    json_parse('{\"page\":\"/\",\"ref\":\"google\"}')
  ),
  (
    'e002',
    'u01',
    'purchase',
    from_iso8601_timestamp('2026-02-10T18:10:00.000Z'),
    from_iso8601_timestamp('2026-02-10T18:10:04.000Z'),
    json_parse('{\"amount\":120000,\"currency\":\"VND\"}')
  ),
  (
    'e003',
    'u02',
    'login',
    from_iso8601_timestamp('2026-02-11T00:30:00.000Z'),
    from_iso8601_timestamp('2026-02-11T00:30:02.000Z'),
    json_parse('{\"method\":\"password\"}')
  ),
  (
    'e004',
    'u03',
    'page_view',
    from_iso8601_timestamp('2026-02-11T23:30:00.000Z'),
    from_iso8601_timestamp('2026-02-11T23:30:10.000Z'),
    json_parse('{\"page\":\"/checkout\"}')
  );

-- Quick check (still in UTC session):
SELECT
  event_id,
  event_ts_utc,
  ingest_ts_utc
FROM iceberg.demo_tz.events_src_utc
ORDER BY event_ts_utc;

-- ===== 3) Destination table: "processed" view in Asia/Ho_Chi_Minh =====
DROP TABLE IF EXISTS iceberg.demo_tz.events_dst_hcm;

CREATE TABLE iceberg.demo_tz.events_dst_hcm (
  event_id        VARCHAR,
  user_id         VARCHAR,
  event_name      VARCHAR,
  event_ts_utc    TIMESTAMP(3) WITH TIME ZONE,
  -- Local timestamp (no tz) computed for processing/analytics
  event_ts_hcm    TIMESTAMP(3),
  -- Local business date in HCM (useful for partitions/filters)
  event_date_hcm  DATE,
  event_hour_hcm  INTEGER,
  payload         JSON,
  etl_loaded_at_utc TIMESTAMP(3) WITH TIME ZONE
)
WITH (
  format = 'PARQUET',
  -- Identity partitioning on the local business date
  partitioning = ARRAY['event_date_hcm']
);

-- ===== 4) ETL: read UTC, compute HCM fields, load to destination =====
-- Typical pattern:
-- - Keep the raw instant in UTC (event_ts_utc)
-- - Derive local timestamp/date for business logic (event_ts_hcm / event_date_hcm)
INSERT INTO iceberg.demo_tz.events_dst_hcm (
  event_id,
  user_id,
  event_name,
  event_ts_utc,
  event_ts_hcm,
  event_date_hcm,
  event_hour_hcm,
  payload,
  etl_loaded_at_utc
)
SELECT
  s.event_id,
  s.user_id,
  s.event_name,
  s.event_ts_utc,
  (s.event_ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS event_ts_hcm,
  CAST((s.event_ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS DATE) AS event_date_hcm,
  hour(s.event_ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS event_hour_hcm,
  s.payload,
  now() AS etl_loaded_at_utc
FROM iceberg.demo_tz.events_src_utc s;

-- ===== 5) Validate: show UTC vs HCM side-by-side =====
-- Switch session timezone to HCM for display (optional).
SET SESSION time_zone = 'Asia/Ho_Chi_Minh';

SELECT
  event_id,
  event_ts_utc,
  event_ts_hcm,
  event_date_hcm,
  event_hour_hcm
FROM iceberg.demo_tz.events_dst_hcm
ORDER BY event_ts_utc;

-- Example "business query" by HCM date:
SELECT
  event_date_hcm,
  event_name,
  count(*) AS cnt
FROM iceberg.demo_tz.events_dst_hcm
WHERE event_date_hcm BETWEEN DATE '2026-02-11' AND DATE '2026-02-12'
GROUP BY 1, 2
ORDER BY 1, 2;

-- ===== Notes / pitfalls =====
-- 1) If you store UTC in a column of type TIMESTAMP (without time zone),
--    Trino will interpret it in the SESSION time zone for many operations.
--    For strict "absolute instant" semantics, prefer TIMESTAMP WITH TIME ZONE.
-- 2) To "label" a local timestamp as UTC (only when needed), do:
--      (local_ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AT TIME ZONE 'UTC'
--    But this assumes local_ts is truly in HCM time.
