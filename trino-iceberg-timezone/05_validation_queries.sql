-- ============================================================================
-- 05_validation_queries.sql
-- Các query kiểm tra và validate kết quả chuyển đổi timezone
-- ============================================================================


-- ============================================================================
-- QUERY 1: So sánh UTC vs Vietnam timestamp - Kiểm tra chênh ngày
-- Mục đích: Xác minh các case mà UTC date ≠ Vietnam date
-- ============================================================================

SELECT
    order_id,
    order_created_at_utc,
    order_created_at_vn,
    CAST(order_created_at_utc AS DATE)  AS order_date_utc,
    order_date_vn,
    CASE
        WHEN CAST(order_created_at_utc AS DATE) != order_date_vn
        THEN '⚠️ CHÊNH NGÀY UTC vs VN!'
        ELSE '✅ Cùng ngày'
    END                                 AS date_comparison,
    order_hour_vn,
    order_status
FROM iceberg.lakehouse.fact_orders
ORDER BY order_id;

-- Kết quả mong đợi:
-- | order_id | UTC date   | VN date    | comparison          | hour_vn |
-- |----------|------------|------------|---------------------|---------|
-- | 3001     | 2025-01-15 | 2025-01-15 | ✅ Cùng ngày        | 10      |
-- | 3002     | 2025-01-15 | 2025-01-15 | ✅ Cùng ngày        | 23      |
-- | 3003     | 2025-01-15 | 2025-01-16 | ⚠️ CHÊNH NGÀY!      | 1       |
-- | 3004     | 2025-01-15 | 2025-01-16 | ⚠️ CHÊNH NGÀY!      | 5       |
-- | 3005     | 2025-01-15 | 2025-01-16 | ⚠️ CHÊNH NGÀY!      | 0       |
-- | 3006     | 2025-01-15 | 2025-01-15 | ✅ Cùng ngày        | 14      |
-- | 3007     | 2025-01-15 | 2025-01-15 | ✅ Cùng ngày        | 17      |
-- | 3008     | 2025-01-13 | 2025-01-14 | ⚠️ CHÊNH NGÀY!      | 6       |
-- | 3009     | 2025-01-15 | 2025-01-15 | ✅ Cùng ngày        | 21      |
-- | 3010     | 2025-01-15 | 2025-01-16 | ⚠️ CHÊNH NGÀY!      | 3       |


-- ============================================================================
-- QUERY 2: Đếm đơn hàng theo ngày - So sánh UTC vs Vietnam
-- Mục đích: Cho thấy số liệu BÁO CÁO KHÁC NHAU khi dùng UTC vs Vietnam date
-- ============================================================================

SELECT
    'UTC Date' AS date_type,
    CAST(order_created_at_utc AS DATE) AS report_date,
    COUNT(*) AS order_count,
    SUM(total_amount) AS total_revenue
FROM iceberg.lakehouse.fact_orders
GROUP BY CAST(order_created_at_utc AS DATE)

UNION ALL

SELECT
    'Vietnam Date' AS date_type,
    order_date_vn AS report_date,
    COUNT(*) AS order_count,
    SUM(total_amount) AS total_revenue
FROM iceberg.lakehouse.fact_orders
GROUP BY order_date_vn

ORDER BY date_type, report_date;

-- Kết quả mong đợi:
-- | date_type    | report_date | order_count | total_revenue   |
-- |--------------|-------------|-------------|-----------------|
-- | UTC Date     | 2025-01-13  | 1           | 22,990,000      |  ← UTC: order 3008
-- | UTC Date     | 2025-01-15  | 9           | 221,380,000     |  ← UTC: 9 đơn cùng ngày
-- | Vietnam Date | 2025-01-14  | 1           | 22,990,000      |  ← VN: order 3008
-- | Vietnam Date | 2025-01-15  | 4           | 117,950,000     |  ← VN: chỉ 4 đơn ngày 15
-- | Vietnam Date | 2025-01-16  | 5           | 103,430,000     |  ← VN: 5 đơn chuyển sang 16
--
-- → SỰ KHÁC BIỆT RẤT LỚN! Nếu dùng sai timezone → báo cáo sai!


-- ============================================================================
-- QUERY 3: Kiểm tra khoảng chênh đúng 7 tiếng (UTC+7)
-- Mục đích: Validate rằng mọi conversion đều chênh đúng 7 giờ
-- ============================================================================

SELECT
    order_id,
    order_created_at_utc,
    order_created_at_vn,
    DATE_DIFF('hour', order_created_at_utc, order_created_at_vn) AS hour_diff,
    CASE
        WHEN DATE_DIFF('hour', order_created_at_utc, order_created_at_vn) = 7
        THEN '✅ Đúng +7h'
        ELSE '❌ Sai!'
    END AS validation
FROM iceberg.lakehouse.fact_orders
ORDER BY order_id;


-- ============================================================================
-- QUERY 4: Phân tích đơn hàng theo giờ Vietnam (Business Analytics)
-- Mục đích: Tìm khung giờ cao điểm đặt hàng theo timezone Vietnam
-- ============================================================================

SELECT
    order_hour_vn,
    CASE
        WHEN order_hour_vn BETWEEN 0  AND 5  THEN N'🌙 Khuya (0h-5h)'
        WHEN order_hour_vn BETWEEN 6  AND 11 THEN N'🌅 Sáng (6h-11h)'
        WHEN order_hour_vn BETWEEN 12 AND 17 THEN N'☀️ Chiều (12h-17h)'
        WHEN order_hour_vn BETWEEN 18 AND 23 THEN N'🌆 Tối (18h-23h)'
    END AS time_slot_vn,
    COUNT(*) AS order_count,
    SUM(total_amount) AS total_revenue,
    ROUND(SUM(total_amount) * 100.0 / SUM(SUM(total_amount)) OVER(), 2) AS revenue_pct
FROM iceberg.lakehouse.fact_orders
WHERE order_status != 'CANCELLED'
GROUP BY order_hour_vn
ORDER BY order_hour_vn;


-- ============================================================================
-- QUERY 5: Kiểm tra dim_customers - Vietnam date conversion
-- ============================================================================

SELECT
    customer_id,
    customer_name,
    registered_at_utc,
    registered_at_vn,
    registration_date_vn,
    DATE_DIFF('hour', registered_at_utc, registered_at_vn) AS hour_diff_check,
    -- Kiểm tra case chênh ngày
    CASE
        WHEN CAST(registered_at_utc AS DATE) != registration_date_vn
        THEN N'⚠️ Chênh ngày UTC vs VN'
        ELSE N'✅ Cùng ngày'
    END AS date_check
FROM iceberg.lakehouse.dim_customers
ORDER BY customer_id;


-- ============================================================================
-- QUERY 6: Báo cáo doanh thu hàng ngày theo Vietnam timezone
-- (Query trực tiếp trên fact_orders, không cần agg table)
-- ============================================================================

SELECT
    order_date_vn                                           AS ngay_ban_hang,
    shipping_province                                       AS tinh_thanh,
    COUNT(*)                                                AS so_don_hang,
    COUNT(DISTINCT customer_id)                             AS so_khach_hang,
    SUM(quantity)                                           AS tong_so_luong,
    SUM(total_amount)                                       AS tong_doanh_thu,
    ROUND(AVG(total_amount), 0)                             AS gia_tri_don_tb,
    SUM(CASE WHEN order_status = 'DELIVERED' THEN 1 ELSE 0 END)
                                                            AS don_da_giao,
    SUM(CASE WHEN order_status = 'CANCELLED' THEN 1 ELSE 0 END)
                                                            AS don_da_huy,
    ROUND(
        SUM(CASE WHEN order_status = 'DELIVERED' THEN total_amount ELSE 0 END)
        * 100.0 / NULLIF(SUM(total_amount), 0),
        2
    )                                                       AS ty_le_giao_thanh_cong_pct
FROM iceberg.lakehouse.fact_orders
GROUP BY order_date_vn, shipping_province
ORDER BY order_date_vn, tong_doanh_thu DESC;


-- ============================================================================
-- QUERY 7: Demo - Cách query ĐÚNG và SAI khi làm báo cáo
-- ============================================================================

-- ❌ SAI: Lọc theo ngày 15/01 dùng UTC timestamp
-- → Sẽ bao gồm cả đơn hàng thực tế ngày 16 (VN) vì UTC < 17:00 = VN ngày 15
SELECT
    'SAI - Dùng UTC date' AS method,
    COUNT(*) AS order_count
FROM iceberg.lakehouse.raw_orders
WHERE CAST(order_created_at AS DATE) = DATE '2025-01-15';
-- Kết quả: 9 đơn ← SAI! Bao gồm đơn hàng ngày 16 VN

-- ✅ ĐÚNG: Lọc theo ngày 15/01 dùng Vietnam timezone
-- → Chỉ bao gồm đơn hàng thực sự ngày 15 theo Vietnam
SELECT
    'ĐÚNG - Dùng Vietnam date' AS method,
    COUNT(*) AS order_count
FROM iceberg.lakehouse.raw_orders
WHERE CAST(
    CAST(order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS TIMESTAMP(6))
    AS DATE
) = DATE '2025-01-15';
-- Kết quả: 4 đơn ← ĐÚNG! Chỉ đơn thực sự ngày 15 VN

-- ✅ ĐÚNG (Cách tối ưu hơn): Dùng bảng fact_orders đã xử lý sẵn
SELECT
    'ĐÚNG - Dùng fact_orders.order_date_vn' AS method,
    COUNT(*) AS order_count
FROM iceberg.lakehouse.fact_orders
WHERE order_date_vn = DATE '2025-01-15';
-- Kết quả: 4 đơn ← ĐÚNG và NHANH hơn (partition pruning trên order_date_vn)


-- ============================================================================
-- QUERY 8: Demo - Filter theo khoảng thời gian Vietnam trên bảng source
-- Khi cần query trực tiếp bảng source với filter theo Vietnam time
-- ============================================================================

-- Lấy đơn hàng ngày 15/01 Vietnam (00:00 - 23:59:59 VN)
-- Phải convert ngược: VN 00:00 = UTC 17:00 ngày trước, VN 23:59:59 = UTC 16:59:59
SELECT
    order_id,
    order_created_at                                        AS created_utc,
    CAST(
        order_created_at AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Ho_Chi_Minh'
        AS TIMESTAMP(6)
    )                                                       AS created_vn
FROM iceberg.lakehouse.raw_orders
WHERE order_created_at >= TIMESTAMP '2025-01-14 17:00:00'   -- VN ngày 15 00:00 = UTC 14 17:00
  AND order_created_at <  TIMESTAMP '2025-01-15 17:00:00'   -- VN ngày 16 00:00 = UTC 15 17:00
ORDER BY order_created_at;


-- ============================================================================
-- QUERY 9: Aggregate check - Đảm bảo tổng khớp giữa source và target
-- ============================================================================

SELECT
    'raw_orders (source)'   AS table_name,
    COUNT(*)                AS total_rows,
    SUM(total_amount)       AS total_revenue,
    COUNT(DISTINCT order_id) AS unique_orders
FROM iceberg.lakehouse.raw_orders

UNION ALL

SELECT
    'fact_orders (target)'  AS table_name,
    COUNT(*)                AS total_rows,
    SUM(total_amount)       AS total_revenue,
    COUNT(DISTINCT order_id) AS unique_orders
FROM iceberg.lakehouse.fact_orders;

-- Kết quả mong đợi: total_rows, total_revenue, unique_orders phải khớp nhau


-- ============================================================================
-- QUERY 10: Time Travel với Iceberg - Xem dữ liệu tại thời điểm trước
-- (Bonus: Iceberg feature, không liên quan timezone nhưng hữu ích)
-- ============================================================================

-- Xem snapshot history
-- SELECT * FROM iceberg.lakehouse."fact_orders$snapshots" ORDER BY committed_at DESC;

-- Query tại snapshot cụ thể
-- SELECT COUNT(*) FROM iceberg.lakehouse.fact_orders FOR VERSION AS OF <snapshot_id>;
