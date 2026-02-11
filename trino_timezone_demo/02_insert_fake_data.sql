-- =====================================================
-- INSERT FAKE DATA
-- Tạo dữ liệu mẫu cho demo
-- =====================================================

-- =====================================================
-- 1. INSERT DATA VÀO BẢNG CUSTOMERS
-- =====================================================
INSERT INTO lakehouse.demo.customers VALUES
('CUST001', 'Nguyễn Văn An', 'nguyenvanan@email.com', '0901234567', 'Hồ Chí Minh', 
 TIMESTAMP '2023-01-15 02:30:00.000000', TIMESTAMP '2024-06-20 08:15:00.000000'),
('CUST002', 'Trần Thị Bình', 'tranthibinh@email.com', '0907654321', 'Hà Nội', 
 TIMESTAMP '2023-03-20 05:45:00.000000', TIMESTAMP '2024-06-20 08:15:00.000000'),
('CUST003', 'Lê Hoàng Cường', 'lehoangcuong@email.com', '0912345678', 'Đà Nẵng', 
 TIMESTAMP '2023-05-10 07:20:00.000000', TIMESTAMP '2024-06-20 08:15:00.000000'),
('CUST004', 'Phạm Thị Dung', 'phamthidung@email.com', '0923456789', 'Hồ Chí Minh', 
 TIMESTAMP '2023-07-25 03:10:00.000000', TIMESTAMP '2024-06-20 08:15:00.000000'),
('CUST005', 'Hoàng Văn Em', 'hoangvanem@email.com', '0934567890', 'Cần Thơ', 
 TIMESTAMP '2023-09-08 06:30:00.000000', TIMESTAMP '2024-06-20 08:15:00.000000');


-- =====================================================
-- 2. INSERT DATA VÀO BẢNG TRANSACTIONS_SOURCE
-- =====================================================
-- Lưu ý: Tất cả timestamp đều lưu theo UTC
-- Giờ Việt Nam (GMT+7) = UTC + 7 giờ
-- Ví dụ: 9h sáng VN = 2h sáng UTC (9 - 7 = 2)
--        15h chiều VN = 8h sáng UTC (15 - 7 = 8)
--        22h tối VN = 15h chiều UTC (22 - 7 = 15)

-- Ngày 2024-02-10 (Thứ Bảy)
INSERT INTO lakehouse.demo.transactions_source VALUES
-- Giao dịch sáng sớm (7h VN = 0h UTC)
('TXN001', 'CUST001', 'PROD001', 150000.00, 2, 
 TIMESTAMP '2024-02-10 00:15:30.123456', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch giờ hành chính (9h VN = 2h UTC)
('TXN002', 'CUST002', 'PROD002', 250000.00, 1, 
 TIMESTAMP '2024-02-10 02:30:45.234567', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch trưa (12h VN = 5h UTC)
('TXN003', 'CUST003', 'PROD003', 175000.00, 3, 
 TIMESTAMP '2024-02-10 05:20:15.345678', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch chiều (15h VN = 8h UTC)
('TXN004', 'CUST004', 'PROD001', 300000.00, 2, 
 TIMESTAMP '2024-02-10 08:45:22.456789', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch tối (20h VN = 13h UTC)
('TXN005', 'CUST005', 'PROD004', 425000.00, 1, 
 TIMESTAMP '2024-02-10 13:10:35.567890', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch khuya (23h VN = 16h UTC)
('TXN006', 'CUST001', 'PROD002', 180000.00, 4, 
 TIMESTAMP '2024-02-10 16:55:12.678901', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Ngày 2024-02-11 (Chủ Nhật)
INSERT INTO lakehouse.demo.transactions_source VALUES
-- Giao dịch sáng (8h VN = 1h UTC)
('TXN007', 'CUST002', 'PROD005', 520000.00, 2, 
 TIMESTAMP '2024-02-11 01:25:40.789012', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch trưa (11h VN = 4h UTC)
('TXN008', 'CUST003', 'PROD001', 95000.00, 1, 
 TIMESTAMP '2024-02-11 04:35:25.890123', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch chiều (14h VN = 7h UTC)
('TXN009', 'CUST001', 'PROD003', 310000.00, 3, 
 TIMESTAMP '2024-02-11 07:18:50.901234', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch tối (19h VN = 12h UTC)
('TXN010', 'CUST004', 'PROD002', 275000.00, 2, 
 TIMESTAMP '2024-02-11 12:42:33.012345', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Ngày 2024-02-12 (Thứ Hai - ngày làm việc)
INSERT INTO lakehouse.demo.transactions_source VALUES
-- Giao dịch sáng trong giờ hành chính (9h30 VN = 2h30 UTC)
('TXN011', 'CUST005', 'PROD004', 450000.00, 1, 
 TIMESTAMP '2024-02-12 02:30:15.123456', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch trưa trong giờ hành chính (10h45 VN = 3h45 UTC)
('TXN012', 'CUST002', 'PROD001', 185000.00, 2, 
 TIMESTAMP '2024-02-12 03:45:28.234567', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch chiều trong giờ hành chính (14h VN = 7h UTC)
('TXN013', 'CUST003', 'PROD005', 615000.00, 3, 
 TIMESTAMP '2024-02-12 07:15:42.345678', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch cuối giờ trong giờ hành chính (16h30 VN = 9h30 UTC)
('TXN014', 'CUST001', 'PROD002', 220000.00, 1, 
 TIMESTAMP '2024-02-12 09:30:55.456789', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch ngoài giờ hành chính (18h30 VN = 11h30 UTC)
('TXN015', 'CUST004', 'PROD003', 380000.00, 2, 
 TIMESTAMP '2024-02-12 11:30:18.567890', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch tối ngoài giờ (21h VN = 14h UTC)
('TXN016', 'CUST005', 'PROD001', 125000.00, 1, 
 TIMESTAMP '2024-02-12 14:22:44.678901', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Ngày 2024-02-13 (Thứ Ba)
INSERT INTO lakehouse.demo.transactions_source VALUES
-- Giao dịch đầu giờ hành chính (8h VN = 1h UTC)
('TXN017', 'CUST001', 'PROD004', 565000.00, 2, 
 TIMESTAMP '2024-02-13 01:05:20.789012', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch giữa buổi sáng (10h VN = 3h UTC)
('TXN018', 'CUST002', 'PROD005', 725000.00, 1, 
 TIMESTAMP '2024-02-13 03:25:35.890123', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch buổi trưa (12h30 VN = 5h30 UTC)
('TXN019', 'CUST003', 'PROD002', 195000.00, 3, 
 TIMESTAMP '2024-02-13 05:30:48.901234', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
-- Giao dịch buổi chiều (15h45 VN = 8h45 UTC)
('TXN020', 'CUST004', 'PROD001', 415000.00, 2, 
 TIMESTAMP '2024-02-13 08:45:12.012345', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);


-- =====================================================
-- KIỂM TRA DỮ LIỆU
-- =====================================================
-- Xem dữ liệu với timezone conversion
SELECT 
    transaction_id,
    customer_id,
    amount,
    -- Timestamp gốc (UTC)
    transaction_time AS transaction_time_utc,
    -- Convert sang giờ Vietnam
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS transaction_time_vn,
    -- Lấy ngày theo giờ Vietnam
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS transaction_date_vn,
    -- Lấy giờ trong ngày theo giờ Vietnam
    HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    -- Check giờ hành chính (8h-17h)
    CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN 'Giờ hành chính'
        ELSE 'Ngoài giờ'
    END AS time_category
FROM lakehouse.demo.transactions_source
ORDER BY transaction_time;
