-- ============================================================================
-- 03_fake_data.sql
-- Insert dữ liệu giả lập vào bảng nguồn (Bronze / Raw Layer)
--
-- QUAN TRỌNG: Tất cả timestamp trong bảng nguồn đều là UTC
-- Ví dụ: Đơn hàng được tạo lúc 10:00 sáng giờ Vietnam (10:00 ICT)
--         → Lưu vào Iceberg là 03:00 UTC (trừ 7 tiếng)
-- ============================================================================


-- ============================================================================
-- 1. Insert dữ liệu raw_products
-- ============================================================================

INSERT INTO iceberg.lakehouse.raw_products
VALUES
    -- product_id, product_name, category, subcategory, brand, price, cost,
    -- created_at (UTC), updated_at (UTC), ingested_at (UTC), batch_id

    (1001, N'iPhone 15 Pro Max 256GB',   N'Điện thoại', N'Smartphone',   'Apple',     34990000.00, 28000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1002, N'Samsung Galaxy S24 Ultra',   N'Điện thoại', N'Smartphone',   'Samsung',   31990000.00, 25000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1003, N'MacBook Air M3 15 inch',     N'Laptop',     N'Ultrabook',    'Apple',     37990000.00, 30000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1004, N'AirPods Pro 2',              N'Phụ kiện',   N'Tai nghe',     'Apple',      6990000.00,  5000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1005, N'Xiaomi Redmi Note 13 Pro',   N'Điện thoại', N'Smartphone',   'Xiaomi',     8490000.00,  6000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1006, N'Dell XPS 15',                N'Laptop',     N'Ultrabook',    'Dell',      42990000.00, 34000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1007, N'Samsung Galaxy Tab S9',      N'Tablet',     N'Tablet',       'Samsung',   22990000.00, 18000000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101'),
    (1008, N'Logitech MX Master 3S',      N'Phụ kiện',   N'Chuột',        'Logitech',   2490000.00,  1800000.00, TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2024-12-31 17:00:00.000000', TIMESTAMP '2025-01-01 00:00:00.000000', 'BATCH_20250101')
;


-- ============================================================================
-- 2. Insert dữ liệu raw_customers
-- ============================================================================

INSERT INTO iceberg.lakehouse.raw_customers
VALUES
    -- customer_id, customer_name, email, phone, province, city,
    -- registration_source, registered_at (UTC), last_login_at (UTC),
    -- updated_at (UTC), ingested_at (UTC), batch_id

    -- Khách đăng ký lúc 8:00 sáng VN = 01:00 UTC
    (2001, N'Nguyễn Văn An',    'an.nguyen@gmail.com',    '0901234567', N'Hồ Chí Minh',  N'Quận 1',      'WEB',    TIMESTAMP '2025-01-05 01:00:00.000000', TIMESTAMP '2025-01-15 02:30:00.000000', TIMESTAMP '2025-01-15 02:30:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115'),
    -- Khách đăng ký lúc 22:00 VN = 15:00 UTC
    (2002, N'Trần Thị Bình',    'binh.tran@yahoo.com',    '0912345678', N'Hà Nội',        N'Hoàn Kiếm',   'MOBILE', TIMESTAMP '2025-01-06 15:00:00.000000', TIMESTAMP '2025-01-14 16:00:00.000000', TIMESTAMP '2025-01-14 16:00:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115'),
    -- Khách đăng ký lúc 23:30 VN = 16:30 UTC
    (2003, N'Lê Hoàng Cường',   'cuong.le@outlook.com',   '0923456789', N'Đà Nẵng',       N'Hải Châu',    'WEB',    TIMESTAMP '2025-01-07 16:30:00.000000', TIMESTAMP '2025-01-13 08:00:00.000000', TIMESTAMP '2025-01-13 08:00:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115'),
    -- Khách đăng ký lúc 0:30 VN ngày 8/1 = 17:30 UTC ngày 7/1 (CHÊNH NGÀY!)
    (2004, N'Phạm Minh Đức',    'duc.pham@gmail.com',     '0934567890', N'Cần Thơ',       N'Ninh Kiều',   'STORE',  TIMESTAMP '2025-01-07 17:30:00.000000', TIMESTAMP '2025-01-12 22:00:00.000000', TIMESTAMP '2025-01-12 22:00:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115'),
    -- Khách đăng ký lúc 6:00 sáng VN = 23:00 UTC ngày trước (CHÊNH NGÀY!)
    (2005, N'Hoàng Thị Em',     'em.hoang@gmail.com',     '0945678901', N'Hải Phòng',     N'Lê Chân',     'MOBILE', TIMESTAMP '2025-01-08 23:00:00.000000', TIMESTAMP '2025-01-11 01:00:00.000000', TIMESTAMP '2025-01-11 01:00:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115'),
    -- Khách đăng ký lúc 14:00 VN = 07:00 UTC
    (2006, N'Võ Thanh Phong',   'phong.vo@gmail.com',     '0956789012', N'Bình Dương',    N'Thủ Dầu Một', 'WEB',    TIMESTAMP '2025-01-09 07:00:00.000000', TIMESTAMP '2025-01-10 09:00:00.000000', TIMESTAMP '2025-01-10 09:00:00.000000', TIMESTAMP '2025-01-15 10:00:00.000000', 'BATCH_20250115')
;


-- ============================================================================
-- 3. Insert dữ liệu raw_orders
-- Chú ý: Các case đặc biệt liên quan đến timezone
-- ============================================================================

INSERT INTO iceberg.lakehouse.raw_orders
VALUES
    -- ========================================================================
    -- CASE 1: Đơn hàng tạo ban ngày Vietnam → cùng ngày UTC
    -- VN: 2025-01-15 10:00 (sáng) → UTC: 2025-01-15 03:00
    -- ========================================================================
    (
        3001, 2001, 1001, N'iPhone 15 Pro Max 256GB', 1, 34990000.00, 34990000.00,
        'VND', 'DELIVERED',
        N'Nguyễn Văn An', 'an.nguyen@gmail.com', '0901234567', N'Hồ Chí Minh',
        'API', 'orders_db.orders',
        TIMESTAMP '2025-01-15 03:00:00.000000',   -- order_created_at (UTC) → VN: 10:00
        TIMESTAMP '2025-01-15 03:30:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 03:05:00.000000',   -- payment_at (UTC)        → VN: 10:05
        TIMESTAMP '2025-01-15 10:00:00.000000',   -- shipped_at (UTC)        → VN: 17:00
        TIMESTAMP '2025-01-16 05:00:00.000000',   -- delivered_at (UTC)      → VN: 12:00 ngày 16
        TIMESTAMP '2025-01-15 17:00:00.000000',   -- ingested_at (UTC)
        'BATCH_20250115_PM'
    ),

    -- ========================================================================
    -- CASE 2: Đơn hàng tạo tối muộn Vietnam → CHÊNH NGÀY với UTC
    -- VN: 2025-01-15 23:30 (tối) → UTC: 2025-01-15 16:30
    -- Vẫn cùng ngày, nhưng gần ranh giới
    -- ========================================================================
    (
        3002, 2002, 1002, N'Samsung Galaxy S24 Ultra', 1, 31990000.00, 31990000.00,
        'VND', 'SHIPPED',
        N'Trần Thị Bình', 'binh.tran@yahoo.com', '0912345678', N'Hà Nội',
        'CDC', 'orders_db.orders',
        TIMESTAMP '2025-01-15 16:30:00.000000',   -- order_created_at (UTC) → VN: 23:30 ngày 15
        TIMESTAMP '2025-01-15 17:00:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 16:35:00.000000',   -- payment_at (UTC)        → VN: 23:35 ngày 15
        TIMESTAMP '2025-01-16 02:00:00.000000',   -- shipped_at (UTC)        → VN: 09:00 ngày 16
        NULL,                                       -- delivered_at: chưa giao
        TIMESTAMP '2025-01-16 00:00:00.000000',   -- ingested_at (UTC)
        'BATCH_20250116_AM'
    ),

    -- ========================================================================
    -- CASE 3: Đơn hàng tạo sau nửa đêm Vietnam → CHÊNH NGÀY QUAN TRỌNG
    -- VN: 2025-01-16 01:30 (rạng sáng 16) → UTC: 2025-01-15 18:30 (chiều 15)
    -- UTC ngày 15 nhưng Vietnam đã sang ngày 16!
    -- ========================================================================
    (
        3003, 2003, 1003, N'MacBook Air M3 15 inch', 1, 37990000.00, 37990000.00,
        'VND', 'CONFIRMED',
        N'Lê Hoàng Cường', 'cuong.le@outlook.com', '0923456789', N'Đà Nẵng',
        'API', 'orders_db.orders',
        TIMESTAMP '2025-01-15 18:30:00.000000',   -- order_created_at (UTC) → VN: 01:30 ngày 16!
        TIMESTAMP '2025-01-15 19:00:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 18:32:00.000000',   -- payment_at (UTC)
        NULL,                                       -- shipped_at: chưa ship
        NULL,                                       -- delivered_at: chưa giao
        TIMESTAMP '2025-01-16 00:00:00.000000',
        'BATCH_20250116_AM'
    ),

    -- ========================================================================
    -- CASE 4: Đơn hàng tạo lúc 5:00 sáng Vietnam → CHÊNH NGÀY
    -- VN: 2025-01-16 05:00 (sáng 16) → UTC: 2025-01-15 22:00 (tối 15)
    -- UTC vẫn ngày 15 nhưng Vietnam đã là ngày 16!
    -- ========================================================================
    (
        3004, 2004, 1005, N'Xiaomi Redmi Note 13 Pro', 2, 8490000.00, 16980000.00,
        'VND', 'DELIVERED',
        N'Phạm Minh Đức', 'duc.pham@gmail.com', '0934567890', N'Cần Thơ',
        'FILE_IMPORT', 'orders_csv',
        TIMESTAMP '2025-01-15 22:00:00.000000',   -- order_created_at (UTC) → VN: 05:00 ngày 16!
        TIMESTAMP '2025-01-15 22:30:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 22:02:00.000000',   -- payment_at (UTC)
        TIMESTAMP '2025-01-16 03:00:00.000000',   -- shipped_at (UTC)        → VN: 10:00 ngày 16
        TIMESTAMP '2025-01-16 10:00:00.000000',   -- delivered_at (UTC)      → VN: 17:00 ngày 16
        TIMESTAMP '2025-01-16 12:00:00.000000',
        'BATCH_20250116_PM'
    ),

    -- ========================================================================
    -- CASE 5: Đơn hàng tạo đúng nửa đêm Vietnam → CHÊNH NGÀY
    -- VN: 2025-01-16 00:00:00 → UTC: 2025-01-15 17:00:00
    -- ========================================================================
    (
        3005, 2005, 1004, N'AirPods Pro 2', 1, 6990000.00, 6990000.00,
        'VND', 'PENDING',
        N'Hoàng Thị Em', 'em.hoang@gmail.com', '0945678901', N'Hải Phòng',
        'API', 'orders_db.orders',
        TIMESTAMP '2025-01-15 17:00:00.000000',   -- order_created_at (UTC) → VN: 00:00 ngày 16!
        TIMESTAMP '2025-01-15 17:00:00.000000',   -- order_updated_at (UTC)
        NULL,                                       -- payment_at: chưa thanh toán
        NULL,
        NULL,
        TIMESTAMP '2025-01-16 00:00:00.000000',
        'BATCH_20250116_AM'
    ),

    -- ========================================================================
    -- CASE 6: Đơn hàng tạo ban ngày bình thường
    -- VN: 2025-01-15 14:00 → UTC: 2025-01-15 07:00 (cùng ngày)
    -- ========================================================================
    (
        3006, 2006, 1006, N'Dell XPS 15', 1, 42990000.00, 42990000.00,
        'VND', 'DELIVERED',
        N'Võ Thanh Phong', 'phong.vo@gmail.com', '0956789012', N'Bình Dương',
        'CDC', 'orders_db.orders',
        TIMESTAMP '2025-01-15 07:00:00.000000',   -- order_created_at (UTC) → VN: 14:00 ngày 15
        TIMESTAMP '2025-01-15 07:30:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 07:10:00.000000',   -- payment_at (UTC)
        TIMESTAMP '2025-01-15 14:00:00.000000',   -- shipped_at (UTC)        → VN: 21:00 ngày 15
        TIMESTAMP '2025-01-16 07:00:00.000000',   -- delivered_at (UTC)      → VN: 14:00 ngày 16
        TIMESTAMP '2025-01-15 17:00:00.000000',
        'BATCH_20250115_PM'
    ),

    -- ========================================================================
    -- CASE 7: Đơn hàng thêm - cuối giờ làm việc Vietnam
    -- VN: 2025-01-15 17:45 → UTC: 2025-01-15 10:45
    -- ========================================================================
    (
        3007, 2001, 1008, N'Logitech MX Master 3S', 2, 2490000.00, 4980000.00,
        'VND', 'CONFIRMED',
        N'Nguyễn Văn An', 'an.nguyen@gmail.com', '0901234567', N'Hồ Chí Minh',
        'API', 'orders_db.orders',
        TIMESTAMP '2025-01-15 10:45:00.000000',   -- order_created_at (UTC) → VN: 17:45 ngày 15
        TIMESTAMP '2025-01-15 11:00:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-15 10:47:00.000000',   -- payment_at (UTC)
        NULL,
        NULL,
        TIMESTAMP '2025-01-15 17:00:00.000000',
        'BATCH_20250115_PM'
    ),

    -- ========================================================================
    -- CASE 8: Đơn hàng lúc 6:30 sáng VN ngày khác
    -- VN: 2025-01-14 06:30 → UTC: 2025-01-13 23:30 (CHÊNH NGÀY!)
    -- ========================================================================
    (
        3008, 2003, 1007, N'Samsung Galaxy Tab S9', 1, 22990000.00, 22990000.00,
        'VND', 'DELIVERED',
        N'Lê Hoàng Cường', 'cuong.le@outlook.com', '0923456789', N'Đà Nẵng',
        'API', 'orders_db.orders',
        TIMESTAMP '2025-01-13 23:30:00.000000',   -- order_created_at (UTC) → VN: 06:30 ngày 14!
        TIMESTAMP '2025-01-14 00:00:00.000000',   -- order_updated_at (UTC)
        TIMESTAMP '2025-01-13 23:35:00.000000',   -- payment_at (UTC)
        TIMESTAMP '2025-01-14 04:00:00.000000',   -- shipped_at (UTC)        → VN: 11:00 ngày 14
        TIMESTAMP '2025-01-14 10:00:00.000000',   -- delivered_at (UTC)      → VN: 17:00 ngày 14
        TIMESTAMP '2025-01-14 17:00:00.000000',
        'BATCH_20250114_PM'
    ),

    -- ========================================================================
    -- CASE 9: Đơn hàng cancelled - tạo tối muộn
    -- VN: 2025-01-15 21:00 → UTC: 2025-01-15 14:00
    -- ========================================================================
    (
        3009, 2005, 1001, N'iPhone 15 Pro Max 256GB', 1, 34990000.00, 34990000.00,
        'VND', 'CANCELLED',
        N'Hoàng Thị Em', 'em.hoang@gmail.com', '0945678901', N'Hải Phòng',
        'MOBILE', 'orders_db.orders',
        TIMESTAMP '2025-01-15 14:00:00.000000',   -- order_created_at (UTC) → VN: 21:00 ngày 15
        TIMESTAMP '2025-01-15 14:30:00.000000',   -- order_updated_at (UTC)
        NULL,
        NULL,
        NULL,
        TIMESTAMP '2025-01-15 17:00:00.000000',
        'BATCH_20250115_PM'
    ),

    -- ========================================================================
    -- CASE 10: Đơn hàng lúc 3:00 sáng VN (giờ khuya)
    -- VN: 2025-01-16 03:00 → UTC: 2025-01-15 20:00 (CHÊNH NGÀY!)
    -- ========================================================================
    (
        3010, 2002, 1005, N'Xiaomi Redmi Note 13 Pro', 3, 8490000.00, 25470000.00,
        'VND', 'PENDING',
        N'Trần Thị Bình', 'binh.tran@yahoo.com', '0912345678', N'Hà Nội',
        'MOBILE', 'orders_db.orders',
        TIMESTAMP '2025-01-15 20:00:00.000000',   -- order_created_at (UTC) → VN: 03:00 ngày 16!
        TIMESTAMP '2025-01-15 20:00:00.000000',   -- order_updated_at (UTC)
        NULL,
        NULL,
        NULL,
        TIMESTAMP '2025-01-16 00:00:00.000000',
        'BATCH_20250116_AM'
    )
;
