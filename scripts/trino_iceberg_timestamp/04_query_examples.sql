-- =============================================================================
-- Trino Iceberg: Ví dụ truy vấn với timezone Asia/Ho_Chi_Minh
-- =============================================================================

-- 1. Lấy events theo "ngày ở Việt Nam" (ví dụ: 11/02/2025)
SELECT *
FROM iceberg.default.events_processed
WHERE partition_date_hcm = DATE '2025-02-11'
ORDER BY created_at_hcm;

-- 2. Lấy events trong khoảng giờ làm việc HCM (08:00 - 17:59)
SELECT
    event_id,
    event_name,
    created_at_hcm,
    EXTRACT(HOUR FROM created_at_hcm) AS hour_hcm
FROM iceberg.default.events_processed
WHERE EXTRACT(HOUR FROM created_at_hcm) BETWEEN 8 AND 17
ORDER BY created_at_hcm;

-- 3. Filter theo ngày UTC (nếu cần so sánh với partition gốc)
SELECT *
FROM iceberg.default.events_processed
WHERE partition_date = DATE '2025-02-11';

-- 4. Chuyển từ HCM local time sang UTC (ví dụ: query theo thời gian nhập)
-- User nhập: "2025-02-11 08:00" (giờ HCM) -> tìm events tương ứng
SELECT *
FROM iceberg.default.events_processed
WHERE created_at_utc = (
    TIMESTAMP '2025-02-11 08:00:00'
    AT TIME ZONE 'Asia/Ho_Chi_Minh'
    AT TIME ZONE 'UTC'
);

-- 5. Aggregate theo ngày HCM
SELECT
    partition_date_hcm AS ngay_hcm,
    COUNT(*) AS so_event,
    COUNT(DISTINCT event_name) AS so_loai_event
FROM iceberg.default.events_processed
GROUP BY partition_date_hcm
ORDER BY ngay_hcm;
