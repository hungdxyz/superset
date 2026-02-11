-- =============================================================================
-- Trino Iceberg: DDL - Tạo bảng nguồn và bảng đích
-- Timestamp lưu theo chuẩn UTC, xử lý theo timezone Asia/Ho_Chi_Minh
-- =============================================================================

-- Tạo catalog và schema (nếu chưa có)
-- Giả sử sử dụng iceberg catalog: iceberg.default

-- -----------------------------------------------------------------------------
-- BẢNG NGUỒN (Source): events_raw
-- Lưu timestamp ở dạng TIMESTAMP WITH TIME ZONE (UTC)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS iceberg.default.events_raw (
    event_id         VARCHAR(36),
    event_name      VARCHAR(100),
    event_data      VARCHAR(500),
    -- Timestamp UTC bắt buộc trong lakehouse
    created_at_utc  TIMESTAMP(6) WITH TIME ZONE,
    updated_at_utc  TIMESTAMP(6) WITH TIME ZONE,
    partition_date  DATE  -- Partition theo ngày (UTC)
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['partition_date'],
    sorted_by = ARRAY['created_at_utc']
);

-- -----------------------------------------------------------------------------
-- BẢNG ĐÍCH (Destination): events_processed
-- Chứa thêm cột đã chuyển sang Asia/Ho_Chi_Minh
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS iceberg.default.events_processed (
    event_id              VARCHAR(36),
    event_name            VARCHAR(100),
    event_data            VARCHAR(500),
    -- Giữ nguyên UTC trong lakehouse
    created_at_utc        TIMESTAMP(6) WITH TIME ZONE,
    updated_at_utc        TIMESTAMP(6) WITH TIME ZONE,
    -- Cột phục vụ xử lý theo timezone Asia/Ho_Chi_Minh
    created_at_hcm        TIMESTAMP(6),  -- Local time HCM (timezone-aware hiển thị)
    updated_at_hcm        TIMESTAMP(6),
    partition_date        DATE,
    partition_date_hcm     DATE  -- Ngày theo HCM timezone
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['partition_date'],
    sorted_by = ARRAY['created_at_utc']
);

-- Xem cấu trúc bảng
DESCRIBE iceberg.default.events_raw;
DESCRIBE iceberg.default.events_processed;
