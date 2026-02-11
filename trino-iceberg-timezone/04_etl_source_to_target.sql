-- ============================================================================
-- 04_etl_source_to_target.sql
-- ETL Script: Chuyển đổi dữ liệu từ bảng nguồn (Bronze) sang bảng đích (Silver)
--
-- TRỌNG TÂM: Xử lý chuyển đổi UTC → Asia/Ho_Chi_Minh (UTC+7)
--
-- Cách Trino xử lý timezone với Iceberg:
--   1. Iceberg chỉ lưu TIMESTAMP(6) without timezone → giá trị là UTC
--   2. Dùng AT TIME ZONE 'Asia/Ho_Chi_Minh' để chuyển đổi
--   3. Cast lại về TIMESTAMP(6) để lưu vào Iceberg (strip timezone info)
--   4. Cột _vn chứa giá trị đã shift, cột _utc giữ nguyên
-- ============================================================================


-- ============================================================================
-- BƯỚC 0: Định nghĩa biến ETL batch
-- ============================================================================
-- Trong thực tế, batch_id thường được truyền từ orchestrator (Airflow, etc.)
-- Ở đây ta dùng format_datetime để tạo batch_id

-- SET SESSION timezone = 'UTC';  -- Đảm bảo session timezone là UTC


-- ============================================================================
-- BƯỚC 1: ETL dim_customers
-- Chuyển đổi timestamp từ UTC sang Vietnam timezone
-- ============================================================================

INSERT INTO iceberg.lakehouse.dim_customers
SELECT
    -- Surrogate key (dùng customer_id làm key đơn giản cho demo)
    customer_id                                             AS customer_key,
    customer_id,

    -- Attributes (pass through)
    customer_name,
    email,
    phone,
    province,
    city,
    registration_source,

    -- ========================================================================
    -- TIMESTAMP UTC: Giữ nguyên giá trị từ source
    -- ========================================================================
    registered_at                                           AS registered_at_utc,
    last_login_at                                           AS last_login_at_utc,

    -- ========================================================================
    -- TIMESTAMP VIETNAM: Chuyển đổi UTC → Asia/Ho_Chi_Minh
    --
    -- Cách thức:
    --   1. registered_at là TIMESTAMP without timezone, Trino coi nó theo session TZ
    --   2. Ta cần interpret nó là UTC rồi convert sang Vietnam
    --   3. Dùng: CAST(ts AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    --      Bước AT TIME ZONE 'UTC': Đánh dấu timestamp này là UTC
    --      Bước AT TIME ZONE 'Asia/Ho_Chi_Minh': Chuyển sang Vietnam
    --      Bước CAST AS TIMESTAMP(6): Strip timezone info để lưu Iceberg
    --
    -- Hoặc đơn giản hơn nếu session timezone = UTC:
    --   CAST(ts + INTERVAL '7' HOUR AS TIMESTAMP(6))
    --   → Nhưng cách này KHÔNG an toàn vì không handle DST edge cases
    --     (Vietnam không có DST nhưng best practice vẫn dùng AT TIME ZONE)
    -- ========================================================================
    CAST(
        registered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
        AS TIMESTAMP(6)
    )                                                       AS registered_at_vn,

    CAST(
        last_login_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
        AS TIMESTAMP(6)
    )                                                       AS last_login_at_vn,

    -- DATE theo Vietnam timezone
    CAST(
        CAST(registered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        AS DATE
    )                                                       AS registration_date_vn,

    CAST(
        CAST(last_login_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        AS DATE
    )                                                       AS last_login_date_vn,

    -- ETL Metadata
    CURRENT_TIMESTAMP(6)                                    AS etl_loaded_at_utc,
    'ETL_DIM_CUSTOMERS_' || CAST(CURRENT_DATE AS VARCHAR)   AS etl_batch_id

FROM iceberg.lakehouse.raw_customers
;


-- ============================================================================
-- BƯỚC 2: ETL fact_orders
-- Đây là bảng chính minh họa toàn bộ chiến lược timezone conversion
-- ============================================================================

INSERT INTO iceberg.lakehouse.fact_orders
SELECT
    -- Surrogate key
    order_id                                                AS order_key,

    -- Foreign keys
    order_id,
    customer_id,
    product_id,

    -- Pass-through attributes
    product_name,
    quantity,
    unit_price,
    total_amount,
    currency,
    order_status,
    shipping_province,
    source_system,

    -- ========================================================================
    -- TIMESTAMP UTC: Giữ nguyên từ source
    -- ========================================================================
    order_created_at                                        AS order_created_at_utc,
    order_updated_at                                        AS order_updated_at_utc,
    payment_at                                              AS payment_at_utc,
    shipped_at                                              AS shipped_at_utc,
    delivered_at                                            AS delivered_at_utc,

    -- ========================================================================
    -- TIMESTAMP VIETNAM (Asia/Ho_Chi_Minh = UTC+7)
    --
    -- Pattern chuyển đổi:
    --   CAST(<utc_timestamp> AT TIME ZONE 'UTC'
    --                         AT TIME ZONE 'Asia/Ho_Chi_Minh'
    --        AS TIMESTAMP(6))
    --
    -- Giải thích từng bước:
    --   AT TIME ZONE 'UTC'             → Gắn nhãn: "đây là UTC"
    --   AT TIME ZONE 'Asia/Ho_Chi_Minh' → Chuyển sang: "hiển thị theo VN"
    --   CAST AS TIMESTAMP(6)           → Bỏ timezone info (Iceberg yêu cầu)
    -- ========================================================================
    CAST(
        order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
        AS TIMESTAMP(6)
    )                                                       AS order_created_at_vn,

    CAST(
        order_updated_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
        AS TIMESTAMP(6)
    )                                                       AS order_updated_at_vn,

    -- Xử lý NULL-safe cho các cột nullable
    CASE
        WHEN payment_at IS NOT NULL THEN
            CAST(payment_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        ELSE NULL
    END                                                     AS payment_at_vn,

    CASE
        WHEN shipped_at IS NOT NULL THEN
            CAST(shipped_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        ELSE NULL
    END                                                     AS shipped_at_vn,

    CASE
        WHEN delivered_at IS NOT NULL THEN
            CAST(delivered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        ELSE NULL
    END                                                     AS delivered_at_vn,

    -- ========================================================================
    -- DATE & TIME DIMENSIONS theo Vietnam timezone
    -- Dùng cho báo cáo: join dim_date, group by ngày/giờ/tuần Vietnam
    -- ========================================================================

    -- Ngày đặt hàng theo Vietnam (QUAN TRỌNG cho partition & báo cáo!)
    CAST(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
        AS DATE
    )                                                       AS order_date_vn,

    -- Giờ đặt hàng theo Vietnam (0-23)
    HOUR(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_hour_vn,

    -- Thứ trong tuần (1=Monday .. 7=Sunday) theo Vietnam
    DAY_OF_WEEK(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_day_of_week_vn,

    -- Tuần trong năm theo Vietnam
    WEEK(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_week_vn,

    -- Tháng theo Vietnam
    MONTH(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_month_vn,

    -- Quý theo Vietnam
    QUARTER(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_quarter_vn,

    -- Năm theo Vietnam
    YEAR(
        CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    )                                                       AS order_year_vn,

    -- Ngày thanh toán theo Vietnam
    CASE
        WHEN payment_at IS NOT NULL THEN
            CAST(CAST(payment_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE)
        ELSE NULL
    END                                                     AS payment_date_vn,

    -- Ngày giao hàng theo Vietnam
    CASE
        WHEN delivered_at IS NOT NULL THEN
            CAST(CAST(delivered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE)
        ELSE NULL
    END                                                     AS delivered_date_vn,

    -- ========================================================================
    -- CALCULATED METRICS
    -- Tính toán dựa trên Vietnam date (business date)
    -- ========================================================================

    -- Số ngày giao hàng (tính theo Vietnam date)
    CASE
        WHEN delivered_at IS NOT NULL THEN
            DATE_DIFF(
                'day',
                CAST(CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE),
                CAST(CAST(delivered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE)
            )
        ELSE NULL
    END                                                     AS delivery_days,

    -- Giao trong ngày? (so sánh date Vietnam)
    CASE
        WHEN delivered_at IS NOT NULL THEN
            CAST(CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE)
            =
            CAST(CAST(delivered_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6)) AS DATE)
        ELSE NULL
    END                                                     AS is_same_day_delivery,

    -- ETL metadata
    CURRENT_TIMESTAMP(6)                                    AS etl_loaded_at_utc,
    'ETL_FACT_ORDERS_' || CAST(CURRENT_DATE AS VARCHAR)     AS etl_batch_id

FROM iceberg.lakehouse.raw_orders
;


-- ============================================================================
-- BƯỚC 3: ETL agg_daily_sales
-- Aggregate doanh thu theo ngày Vietnam
-- ============================================================================

INSERT INTO iceberg.lakehouse.agg_daily_sales
WITH order_with_vn_tz AS (
    -- CTE: Chuyển đổi timezone 1 lần duy nhất, tránh lặp lại
    SELECT
        *,
        CAST(
            order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
            AS TIMESTAMP(6)
        ) AS created_at_vn
    FROM iceberg.lakehouse.raw_orders
    WHERE order_status != 'CANCELLED'   -- Loại đơn hủy
),
daily_stats AS (
    SELECT
        CAST(created_at_vn AS DATE)         AS sales_date_vn,
        shipping_province,
        order_status,

        COUNT(*)                            AS total_orders,
        SUM(quantity)                       AS total_quantity,
        SUM(total_amount)                   AS total_revenue,
        AVG(total_amount)                   AS avg_order_value,
        MIN(total_amount)                   AS min_order_value,
        MAX(total_amount)                   AS max_order_value
    FROM order_with_vn_tz
    GROUP BY
        CAST(created_at_vn AS DATE),
        shipping_province,
        order_status
),
hourly_distribution AS (
    -- Phân bổ đơn hàng theo giờ Vietnam (cho mỗi ngày + tỉnh + status)
    SELECT
        CAST(created_at_vn AS DATE)         AS sales_date_vn,
        shipping_province,
        order_status,
        HOUR(created_at_vn)                 AS order_hour,
        COUNT(*)                            AS order_count
    FROM order_with_vn_tz
    GROUP BY
        CAST(created_at_vn AS DATE),
        shipping_province,
        order_status,
        HOUR(created_at_vn)
),
peak_hours AS (
    -- Tìm giờ cao điểm
    SELECT
        sales_date_vn,
        shipping_province,
        order_status,
        order_hour                          AS peak_hour_vn
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY sales_date_vn, shipping_province, order_status
                ORDER BY order_count DESC
            ) AS rn
        FROM hourly_distribution
    )
    WHERE rn = 1
)
SELECT
    ds.sales_date_vn,
    ds.shipping_province,
    ds.order_status,

    ds.total_orders,
    ds.total_quantity,
    ds.total_revenue,
    ds.avg_order_value,
    ds.min_order_value,
    ds.max_order_value,

    -- JSON biểu diễn phân bổ theo giờ (simplified)
    NULL                                    AS orders_by_hour_vn,  -- Cần custom aggregation

    ph.peak_hour_vn,

    -- ETL metadata
    CURRENT_TIMESTAMP(6)                    AS etl_loaded_at_utc,
    'ETL_AGG_DAILY_' || CAST(CURRENT_DATE AS VARCHAR) AS etl_batch_id

FROM daily_stats ds
LEFT JOIN peak_hours ph
    ON  ds.sales_date_vn    = ph.sales_date_vn
    AND ds.shipping_province = ph.shipping_province
    AND ds.order_status      = ph.order_status
;
