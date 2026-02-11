-- =============================================================================
-- Trino Iceberg: ETL - Chuyển dữ liệu từ bảng nguồn sang bảng đích
-- Xử lý timezone: UTC (lưu trữ) -> Asia/Ho_Chi_Minh (xử lý)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Script Transfer/Extract-Load (TEL)
-- Nguồn: events_raw (UTC)
-- Đích: events_processed (UTC + cột HCM cho xử lý)
-- -----------------------------------------------------------------------------

INSERT INTO iceberg.default.events_processed (
    event_id,
    event_name,
    event_data,
    created_at_utc,
    updated_at_utc,
    created_at_hcm,
    updated_at_hcm,
    partition_date,
    partition_date_hcm
)
SELECT
    event_id,
    event_name,
    event_data,
    -- Giữ nguyên UTC trong lakehouse
    created_at_utc,
    updated_at_utc,
    -- Chuyển sang Asia/Ho_Chi_Minh để xử lý
    CAST(created_at_utc AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS created_at_hcm,
    CAST(updated_at_utc AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS updated_at_hcm,
    -- Partition date gốc (UTC)
    partition_date,
    -- Partition date theo timezone HCM (quan trọng khi filter theo "ngày ở VN")
    CAST(created_at_utc AT TIME ZONE 'Asia/Ho_Chi_Minh' AS DATE) AS partition_date_hcm
FROM iceberg.default.events_raw;

-- -----------------------------------------------------------------------------
-- Kiểm tra kết quả: So sánh UTC vs HCM
-- -----------------------------------------------------------------------------
SELECT
    event_id,
    event_name,
    created_at_utc AS utc,
    created_at_hcm AS hcm,
    partition_date AS partition_utc,
    partition_date_hcm AS partition_hcm,
    -- Ví dụ: Events có partition_date_hcm khác partition_date (cross-day)
    CASE
        WHEN partition_date != partition_date_hcm THEN 'CROSS_DAY'
        ELSE 'SAME_DAY'
    END AS timezone_note
FROM iceberg.default.events_processed
ORDER BY created_at_utc;
