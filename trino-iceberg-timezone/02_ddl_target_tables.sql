-- ============================================================================
-- 02_ddl_target_tables.sql
-- DDL tạo bảng đích (Silver / Processed Layer) trong Trino Iceberg Lakehouse
--
-- CHIẾN LƯỢC TIMEZONE:
--   - Cột gốc UTC giữ nguyên (suffix _utc) để truy vấn gốc khi cần
--   - Cột chuyển đổi sang Vietnam time (suffix _vn) để phục vụ báo cáo
--   - Cột DATE partition theo ngày Vietnam (business date)
--   - Tất cả vẫn là TIMESTAMP(6) without timezone (Iceberg constraint)
--     nhưng GIÁ TRỊ trong cột _vn đã được shift sang Asia/Ho_Chi_Minh
-- ============================================================================


-- ============================================================================
-- 1. Bảng đích: dim_customers (Dimension khách hàng - SCD Type 1)
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.dim_customers (
    -- Surrogate key
    customer_key        BIGINT,

    -- Natural key
    customer_id         BIGINT,

    -- Attributes
    customer_name       VARCHAR,
    email               VARCHAR,
    phone               VARCHAR,
    province            VARCHAR,
    city                VARCHAR,
    registration_source VARCHAR,

    -- ========================================================================
    -- TIMESTAMP UTC (giá trị gốc, giữ nguyên từ source)
    -- ========================================================================
    registered_at_utc   TIMESTAMP(6),
    last_login_at_utc   TIMESTAMP(6),

    -- ========================================================================
    -- TIMESTAMP VIETNAM (giá trị đã chuyển sang Asia/Ho_Chi_Minh)
    -- Lưu ý: Vẫn là TIMESTAMP(6) without timezone do Iceberg constraint
    -- Nhưng GIÁ TRỊ bên trong đã là Vietnam time (UTC+7)
    -- ========================================================================
    registered_at_vn    TIMESTAMP(6),
    last_login_at_vn    TIMESTAMP(6),

    -- DATE theo Vietnam timezone (dùng cho báo cáo ngày)
    registration_date_vn DATE,
    last_login_date_vn   DATE,

    -- ETL metadata
    etl_loaded_at_utc   TIMESTAMP(6),
    etl_batch_id        VARCHAR
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['registration_date_vn']
);


-- ============================================================================
-- 2. Bảng đích: fact_orders (Fact đơn hàng)
-- ============================================================================
-- Đây là bảng fact chính, chứa dữ liệu đơn hàng đã được làm sạch
-- và enriched với thông tin timezone Vietnam cho báo cáo kinh doanh
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.fact_orders (
    -- Surrogate key
    order_key               BIGINT,

    -- Foreign keys
    order_id                BIGINT,
    customer_id             BIGINT,
    product_id              BIGINT,

    -- Order attributes
    product_name            VARCHAR,
    quantity                INTEGER,
    unit_price              DECIMAL(18, 2),
    total_amount            DECIMAL(18, 2),
    currency                VARCHAR,
    order_status            VARCHAR,
    shipping_province       VARCHAR,
    source_system           VARCHAR,

    -- ========================================================================
    -- TIMESTAMP UTC (giữ nguyên từ source)
    -- ========================================================================
    order_created_at_utc    TIMESTAMP(6),
    order_updated_at_utc    TIMESTAMP(6),
    payment_at_utc          TIMESTAMP(6),
    shipped_at_utc          TIMESTAMP(6),
    delivered_at_utc        TIMESTAMP(6),

    -- ========================================================================
    -- TIMESTAMP VIETNAM (Asia/Ho_Chi_Minh = UTC+7)
    -- Giá trị đã được chuyển đổi, phục vụ báo cáo business
    -- ========================================================================
    order_created_at_vn     TIMESTAMP(6),
    order_updated_at_vn     TIMESTAMP(6),
    payment_at_vn           TIMESTAMP(6),
    shipped_at_vn           TIMESTAMP(6),
    delivered_at_vn         TIMESTAMP(6),

    -- ========================================================================
    -- DATE & TIME DIMENSIONS theo Vietnam timezone
    -- Dùng cho việc join với dim_date, báo cáo theo ngày/giờ Vietnam
    -- ========================================================================
    order_date_vn           DATE,             -- Ngày đặt hàng (Vietnam)
    order_hour_vn           INTEGER,          -- Giờ đặt hàng (0-23, Vietnam)
    order_day_of_week_vn    INTEGER,          -- Thứ trong tuần (1=Mon..7=Sun)
    order_week_vn           INTEGER,          -- Tuần trong năm (Vietnam)
    order_month_vn          INTEGER,          -- Tháng (Vietnam)
    order_quarter_vn        INTEGER,          -- Quý (Vietnam)
    order_year_vn           INTEGER,          -- Năm (Vietnam)

    payment_date_vn         DATE,             -- Ngày thanh toán (Vietnam)
    delivered_date_vn       DATE,             -- Ngày giao hàng (Vietnam)

    -- ========================================================================
    -- CALCULATED METRICS
    -- ========================================================================
    delivery_days           INTEGER,          -- Số ngày giao hàng (delivered - created)
    is_same_day_delivery    BOOLEAN,          -- Giao trong ngày (theo Vietnam date)?

    -- ETL metadata
    etl_loaded_at_utc       TIMESTAMP(6),
    etl_batch_id            VARCHAR
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['order_date_vn'],    -- Partition theo ngày Vietnam!
    sorted_by = ARRAY['order_id']
);


-- ============================================================================
-- 3. Bảng đích: agg_daily_sales (Aggregation doanh thu theo ngày Vietnam)
-- ============================================================================

CREATE TABLE IF NOT EXISTS iceberg.lakehouse.agg_daily_sales (
    -- Dimension keys
    sales_date_vn           DATE,             -- Ngày bán hàng theo Vietnam TZ
    shipping_province       VARCHAR,
    order_status            VARCHAR,

    -- Measures
    total_orders            BIGINT,
    total_quantity          BIGINT,
    total_revenue           DECIMAL(18, 2),
    avg_order_value         DECIMAL(18, 2),
    min_order_value         DECIMAL(18, 2),
    max_order_value         DECIMAL(18, 2),

    -- Phân bổ theo giờ Vietnam (JSON cho phân tích chi tiết)
    orders_by_hour_vn       VARCHAR,          -- JSON: {"0": 5, "1": 3, ...}

    -- Peak hour
    peak_hour_vn            INTEGER,          -- Giờ cao điểm đặt hàng (Vietnam)

    -- ETL metadata
    etl_loaded_at_utc       TIMESTAMP(6),
    etl_batch_id            VARCHAR
)
WITH (
    format = 'PARQUET',
    partitioning = ARRAY['sales_date_vn']
);
