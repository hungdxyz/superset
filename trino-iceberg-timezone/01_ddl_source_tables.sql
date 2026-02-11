-- ============================================================================
-- 01_ddl_source_tables.sql
-- DDL tạo bảng nguồn (Bronze / Raw Layer) trong Trino Iceberg Lakehouse
-- Tất cả timestamp đều lưu theo chuẩn UTC
-- ============================================================================

-- Tạo schema nếu chưa tồn tại
CREATE SCHEMA IF NOT EXISTS iceberg.lakehouse
WITH (location = 's3a://lakehouse/');

-- ============================================================================
-- 1. Bảng nguồn: raw_orders (Đơn hàng thô từ hệ thống)
-- ============================================================================
-- Mô tả: Dữ liệu đơn hàng raw được CDC/ingested từ hệ thống OLTP
-- Tất cả các cột timestamp đều là UTC (bắt buộc của Iceberg)
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.raw_orders (
    -- Primary key
    order_id            BIGINT,

    -- Thông tin đơn hàng
    customer_id         BIGINT,
    product_id          BIGINT,
    product_name        VARCHAR,
    quantity            INTEGER,
    unit_price          DECIMAL(18, 2),
    total_amount        DECIMAL(18, 2),
    currency            VARCHAR,
    order_status        VARCHAR,          -- PENDING, CONFIRMED, SHIPPED, DELIVERED, CANCELLED

    -- Thông tin khách hàng
    customer_name       VARCHAR,
    customer_email      VARCHAR,
    customer_phone      VARCHAR,
    shipping_province   VARCHAR,          -- Tỉnh/Thành phố giao hàng

    -- Nguồn dữ liệu
    source_system       VARCHAR,          -- API, CDC, FILE_IMPORT
    source_table        VARCHAR,

    -- ========================================================================
    -- TIMESTAMP COLUMNS - TẤT CẢ LƯU THEO UTC
    -- Iceberg chỉ hỗ trợ TIMESTAMP(6) without timezone
    -- Giá trị phải được normalize về UTC TRƯỚC KHI insert
    -- ========================================================================
    order_created_at    TIMESTAMP(6),     -- Thời điểm tạo đơn (UTC)
    order_updated_at    TIMESTAMP(6),     -- Thời điểm cập nhật đơn (UTC)
    payment_at          TIMESTAMP(6),     -- Thời điểm thanh toán (UTC)
    shipped_at          TIMESTAMP(6),     -- Thời điểm giao hàng (UTC)
    delivered_at        TIMESTAMP(6),     -- Thời điểm nhận hàng (UTC)

    -- Metadata ingestion
    ingested_at         TIMESTAMP(6),     -- Thời điểm ingest vào lakehouse (UTC)
    batch_id            VARCHAR           -- ID batch ingest
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['day(order_created_at)'],  -- Partition theo ngày UTC
    sorted_by = ARRAY['order_id']
);


-- ============================================================================
-- 2. Bảng nguồn: raw_customers (Khách hàng thô)
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.raw_customers (
    customer_id         BIGINT,
    customer_name       VARCHAR,
    email               VARCHAR,
    phone               VARCHAR,
    province            VARCHAR,
    city                VARCHAR,
    registration_source VARCHAR,          -- WEB, MOBILE, STORE

    -- TIMESTAMP COLUMNS - UTC
    registered_at       TIMESTAMP(6),     -- Thời điểm đăng ký (UTC)
    last_login_at       TIMESTAMP(6),     -- Lần đăng nhập cuối (UTC)
    updated_at          TIMESTAMP(6),     -- Cập nhật cuối (UTC)

    -- Metadata
    ingested_at         TIMESTAMP(6),
    batch_id            VARCHAR
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['day(registered_at)']
);


-- ============================================================================
-- 3. Bảng nguồn: raw_products (Sản phẩm thô)
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.raw_products (
    product_id          BIGINT,
    product_name        VARCHAR,
    category            VARCHAR,
    subcategory         VARCHAR,
    brand               VARCHAR,
    price               DECIMAL(18, 2),
    cost                DECIMAL(18, 2),

    -- TIMESTAMP COLUMNS - UTC
    created_at          TIMESTAMP(6),
    updated_at          TIMESTAMP(6),

    -- Metadata
    ingested_at         TIMESTAMP(6),
    batch_id            VARCHAR
)
WITH (
    format = 'PARQUET'
);
