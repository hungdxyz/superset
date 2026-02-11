-- Trino + Iceberg demo:
-- 1) Source table stores timestamps in UTC (required by lakehouse standard)
-- 2) Processing/reporting uses Asia/Ho_Chi_Minh business time
-- 3) ETL loads transformed data from source to target table
--
-- Run example:
--   trino --file scripts/trino_iceberg_utc_asia_hcm_etl.sql
--
-- Assumption:
--   Iceberg catalog name is "iceberg". Change if your catalog is different.

SET SESSION time_zone = 'Asia/Ho_Chi_Minh';
USE iceberg;

CREATE SCHEMA IF NOT EXISTS raw_zone;
CREATE SCHEMA IF NOT EXISTS curated_zone;

-- ---------------------------------------------------------------------
-- Step 1: Create source table (UTC storage).
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS raw_zone.orders_src_utc;

CREATE TABLE raw_zone.orders_src_utc (
    order_id BIGINT,
    customer_id VARCHAR,
    amount DECIMAL(18, 2),
    status VARCHAR,
    -- IMPORTANT:
    -- This column is TIMESTAMP WITHOUT TIME ZONE but must always contain UTC values.
    event_ts_utc TIMESTAMP(3),
    inserted_at_utc TIMESTAMP(3) WITH TIME ZONE,
    event_date_utc DATE
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['event_date_utc']
);

-- ---------------------------------------------------------------------
-- Step 2: Insert fake UTC data.
-- Includes rows around UTC/HCM day boundary for easy validation.
-- ---------------------------------------------------------------------
INSERT INTO raw_zone.orders_src_utc (
    order_id,
    customer_id,
    amount,
    status,
    event_ts_utc,
    inserted_at_utc,
    event_date_utc
)
VALUES
    (
        1001,
        'CUST_A',
        DECIMAL '120.50',
        'CREATED',
        TIMESTAMP '2026-02-10 16:59:59.000',
        from_iso8601_timestamp('2026-02-10T17:00:05.000Z'),
        DATE '2026-02-10'
    ),
    (
        1002,
        'CUST_B',
        DECIMAL '89.00',
        'PAID',
        TIMESTAMP '2026-02-10 17:00:00.000',
        from_iso8601_timestamp('2026-02-10T17:00:03.000Z'),
        DATE '2026-02-10'
    ),
    (
        1003,
        'CUST_C',
        DECIMAL '305.99',
        'SHIPPED',
        TIMESTAMP '2026-02-11 00:15:00.000',
        from_iso8601_timestamp('2026-02-11T00:15:10.000Z'),
        DATE '2026-02-11'
    ),
    (
        1004,
        'CUST_D',
        DECIMAL '42.25',
        'PAID',
        TIMESTAMP '2026-02-11 15:30:45.000',
        from_iso8601_timestamp('2026-02-11T15:30:50.000Z'),
        DATE '2026-02-11'
    ),
    (
        1005,
        'CUST_E',
        DECIMAL '17.75',
        'CREATED',
        TIMESTAMP '2026-02-11 18:45:00.000',
        from_iso8601_timestamp('2026-02-11T18:45:01.000Z'),
        DATE '2026-02-11'
    );

-- Preview source data with explicit conversion to Asia/Ho_Chi_Minh.
-- Do not rely on session timezone implicitly when source is UTC in a plain TIMESTAMP.
SELECT
    order_id,
    event_ts_utc,
    CAST(at_timezone(with_timezone(event_ts_utc, 'UTC'), 'Asia/Ho_Chi_Minh') AS TIMESTAMP(3)) AS event_ts_hcm,
    CAST(at_timezone(with_timezone(event_ts_utc, 'UTC'), 'Asia/Ho_Chi_Minh') AS DATE) AS business_date_hcm
FROM raw_zone.orders_src_utc
ORDER BY order_id;

-- ---------------------------------------------------------------------
-- Step 3: Create target table (business-friendly timezone projection).
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS curated_zone.orders_fct_hcm;

CREATE TABLE curated_zone.orders_fct_hcm (
    order_id BIGINT,
    customer_id VARCHAR,
    amount DECIMAL(18, 2),
    status VARCHAR,
    event_ts_utc TIMESTAMP(3),
    event_ts_hcm TIMESTAMP(3),
    business_date_hcm DATE,
    etl_loaded_at_utc TIMESTAMP(3) WITH TIME ZONE
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['business_date_hcm']
);

-- ---------------------------------------------------------------------
-- Step 4: ETL source -> target.
-- Range filter is in UTC because source storage is UTC.
-- ---------------------------------------------------------------------
INSERT INTO curated_zone.orders_fct_hcm (
    order_id,
    customer_id,
    amount,
    status,
    event_ts_utc,
    event_ts_hcm,
    business_date_hcm,
    etl_loaded_at_utc
)
SELECT
    s.order_id,
    s.customer_id,
    s.amount,
    s.status,
    s.event_ts_utc,
    CAST(at_timezone(with_timezone(s.event_ts_utc, 'UTC'), 'Asia/Ho_Chi_Minh') AS TIMESTAMP(3)) AS event_ts_hcm,
    CAST(at_timezone(with_timezone(s.event_ts_utc, 'UTC'), 'Asia/Ho_Chi_Minh') AS DATE) AS business_date_hcm,
    current_timestamp AS etl_loaded_at_utc
FROM raw_zone.orders_src_utc s
WHERE s.event_ts_utc >= TIMESTAMP '2026-02-10 00:00:00.000'
  AND s.event_ts_utc < TIMESTAMP '2026-02-12 00:00:00.000';

-- ---------------------------------------------------------------------
-- Step 5: Validation query on target table.
-- ---------------------------------------------------------------------
SELECT
    order_id,
    customer_id,
    amount,
    status,
    event_ts_utc,
    event_ts_hcm,
    business_date_hcm,
    etl_loaded_at_utc
FROM curated_zone.orders_fct_hcm
ORDER BY order_id;
