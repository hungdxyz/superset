-- =============================================================================
-- Trino Iceberg: Fake data - Chèn dữ liệu mẫu với timestamp UTC
-- =============================================================================

-- Xóa dữ liệu cũ (tùy chọn - sử dụng khi cần reset)
-- DELETE FROM iceberg.default.events_raw;

-- -----------------------------------------------------------------------------
-- Chèn dữ liệu giả lập
-- Tất cả timestamp dùng AT TIME ZONE 'UTC'
-- Ví dụ: 2025-02-11 01:00:00 UTC = 2025-02-11 08:00:00 HCM (UTC+7)
-- -----------------------------------------------------------------------------

INSERT INTO iceberg.default.events_raw (
    event_id,
    event_name,
    event_data,
    created_at_utc,
    updated_at_utc,
    partition_date
)
VALUES
    -- Sự kiện 1: 01:00 UTC = 08:00 HCM
    (
        'evt-001',
        'user_login',
        '{"user_id": "u1", "ip": "192.168.1.1"}',
        TIMESTAMP '2025-02-11 01:00:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-11 01:05:00' AT TIME ZONE 'UTC',
        DATE '2025-02-11'
    ),
    -- Sự kiện 2: 02:30 UTC = 09:30 HCM
    (
        'evt-002',
        'order_created',
        '{"order_id": "ord-101", "amount": 1500000}',
        TIMESTAMP '2025-02-11 02:30:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-11 02:31:00' AT TIME ZONE 'UTC',
        DATE '2025-02-11'
    ),
    -- Sự kiện 3: 16:00 UTC = 23:00 HCM (ngày 11)
    (
        'evt-003',
        'payment_success',
        '{"txn_id": "txn-501", "currency": "VND"}',
        TIMESTAMP '2025-02-11 16:00:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-11 16:00:30' AT TIME ZONE 'UTC',
        DATE '2025-02-11'
    ),
    -- Sự kiện 4: 17:00 UTC = 00:00 HCM ngày 12 (quan trọng: cross-day)
    (
        'evt-004',
        'report_generated',
        '{"report_type": "daily", "records": 1500}',
        TIMESTAMP '2025-02-11 17:00:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-11 17:01:00' AT TIME ZONE 'UTC',
        DATE '2025-02-11'
    ),
    -- Sự kiện 5: 16:59 UTC = 23:59 HCM ngày 11
    (
        'evt-005',
        'session_end',
        '{"duration_sec": 3600}',
        TIMESTAMP '2025-02-11 16:59:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-11 16:59:00' AT TIME ZONE 'UTC',
        DATE '2025-02-11'
    ),
    -- Sự kiện 6: Ngày khác
    (
        'evt-006',
        'batch_import',
        '{"batch_id": "b-20250210", "rows": 10000}',
        TIMESTAMP '2025-02-10 18:00:00' AT TIME ZONE 'UTC',
        TIMESTAMP '2025-02-10 18:15:00' AT TIME ZONE 'UTC',
        DATE '2025-02-10'
    );

-- Kiểm tra dữ liệu đã chèn
-- Hiển thị UTC và HCM để so sánh
SELECT
    event_id,
    event_name,
    created_at_utc AS created_utc,
    created_at_utc AT TIME ZONE 'Asia/Ho_Chi_Minh' AS created_hcm,
    partition_date
FROM iceberg.default.events_raw
ORDER BY created_at_utc;
