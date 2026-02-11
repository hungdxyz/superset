-- =====================================================
-- TRINO ICEBERG TIMESTAMP DEMO
-- UTC Storage with Asia/Ho_Chi_Minh Timezone Processing
-- =====================================================

-- Tạo schema nếu chưa tồn tại
CREATE SCHEMA IF NOT EXISTS lakehouse.demo
WITH (location = 's3://your-bucket/demo/');

-- =====================================================
-- 1. BẢNG NGUỒN (SOURCE TABLE)
-- =====================================================
-- Bảng này lưu dữ liệu thô từ hệ thống nguồn
-- Timestamp được lưu theo UTC chuẩn

DROP TABLE IF EXISTS lakehouse.demo.transactions_source;

CREATE TABLE lakehouse.demo.transactions_source (
    transaction_id VARCHAR,
    customer_id VARCHAR,
    product_id VARCHAR,
    amount DECIMAL(10,2),
    quantity INT,
    -- Timestamp trong Iceberg LUÔN lưu theo UTC
    -- Đây là thời gian giao dịch được ghi nhận từ hệ thống
    transaction_time TIMESTAMP(6),
    -- Metadata timestamps
    created_at TIMESTAMP(6),
    updated_at TIMESTAMP(6)
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['day(transaction_time)'],
    location = 's3://your-bucket/demo/transactions_source/'
);

COMMENT ON TABLE lakehouse.demo.transactions_source IS 
'Bảng nguồn chứa dữ liệu giao dịch thô. Tất cả timestamp lưu theo UTC.';

COMMENT ON COLUMN lakehouse.demo.transactions_source.transaction_time IS 
'Thời gian giao dịch lưu theo UTC. Khi xử lý cần convert sang Asia/Ho_Chi_Minh timezone.';


-- =====================================================
-- 2. BẢNG ĐÍCH (DESTINATION TABLE)
-- =====================================================
-- Bảng này lưu dữ liệu đã được xử lý và tổng hợp
-- Vẫn lưu timestamp theo UTC nhưng có thêm cột timezone-aware

DROP TABLE IF EXISTS lakehouse.demo.transactions_processed;

CREATE TABLE lakehouse.demo.transactions_processed (
    transaction_id VARCHAR,
    customer_id VARCHAR,
    product_id VARCHAR,
    amount DECIMAL(10,2),
    quantity INT,
    -- Timestamp gốc (UTC)
    transaction_time_utc TIMESTAMP(6),
    -- Ngày giao dịch theo giờ Vietnam (dùng cho partition)
    transaction_date_vn DATE,
    -- Giờ trong ngày theo giờ Vietnam (0-23)
    transaction_hour_vn INT,
    -- Flag: giao dịch có xảy ra trong giờ làm việc không (8h-17h theo giờ VN)
    is_business_hours BOOLEAN,
    -- Tổng doanh thu tích lũy
    total_revenue DECIMAL(10,2),
    -- Số lượng giao dịch
    transaction_count BIGINT,
    -- Processing metadata
    processed_at TIMESTAMP(6),
    processing_date_vn DATE
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['transaction_date_vn'],
    location = 's3://your-bucket/demo/transactions_processed/'
);

COMMENT ON TABLE lakehouse.demo.transactions_processed IS 
'Bảng đích chứa dữ liệu giao dịch đã xử lý với timezone Asia/Ho_Chi_Minh.';

COMMENT ON COLUMN lakehouse.demo.transactions_processed.transaction_date_vn IS 
'Ngày giao dịch theo giờ Vietnam, được tính từ transaction_time_utc AT TIME ZONE Asia/Ho_Chi_Minh';


-- =====================================================
-- 3. BẢNG DIMENSION - CUSTOMERS
-- =====================================================
DROP TABLE IF EXISTS lakehouse.demo.customers;

CREATE TABLE lakehouse.demo.customers (
    customer_id VARCHAR,
    customer_name VARCHAR,
    email VARCHAR,
    phone VARCHAR,
    city VARCHAR,
    registration_date TIMESTAMP(6),
    last_updated TIMESTAMP(6)
)
WITH (
    format = 'PARQUET',
    location = 's3://your-bucket/demo/customers/'
);


-- =====================================================
-- 4. BẢNG TỔNG HỢP THEO NGÀY (AGGREGATED TABLE)
-- =====================================================
DROP TABLE IF EXISTS lakehouse.demo.daily_summary_vn;

CREATE TABLE lakehouse.demo.daily_summary_vn (
    business_date_vn DATE,
    total_transactions BIGINT,
    total_revenue DECIMAL(15,2),
    avg_transaction_amount DECIMAL(10,2),
    transactions_business_hours BIGINT,
    transactions_after_hours BIGINT,
    unique_customers BIGINT,
    first_transaction_time_vn VARCHAR,
    last_transaction_time_vn VARCHAR,
    created_at TIMESTAMP(6)
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['business_date_vn'],
    location = 's3://your-bucket/demo/daily_summary_vn/'
);

COMMENT ON TABLE lakehouse.demo.daily_summary_vn IS 
'Bảng tổng hợp dữ liệu theo ngày, tính theo timezone Asia/Ho_Chi_Minh';
