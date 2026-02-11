-- =====================================================
-- ETL SCRIPT: XỬ LÝ DỮ LIỆU VỚI TIMEZONE
-- Source: transactions_source (UTC timestamps)
-- Destination: transactions_processed (với timezone processing)
-- =====================================================

-- =====================================================
-- PHẦN 1: ETL CHI TIẾT - PROCESS TỪNG GIAO DỊCH
-- =====================================================
-- Script này xử lý dữ liệu từ bảng source sang bảng processed
-- với các transformation liên quan đến timezone

INSERT INTO lakehouse.demo.transactions_processed
SELECT 
    t.transaction_id,
    t.customer_id,
    t.product_id,
    t.amount,
    t.quantity,
    
    -- Giữ nguyên timestamp UTC gốc
    t.transaction_time AS transaction_time_utc,
    
    -- Convert sang DATE theo timezone Vietnam
    -- Điều này quan trọng vì 1 giao dịch lúc 23h59 UTC có thể là ngày hôm sau ở VN
    DATE(t.transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS transaction_date_vn,
    
    -- Lấy giờ trong ngày theo timezone Vietnam (0-23)
    HOUR(t.transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS transaction_hour_vn,
    
    -- Xác định xem có phải giờ hành chính không (8h-17h theo giờ VN)
    CASE 
        WHEN HOUR(t.transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN true
        ELSE false
    END AS is_business_hours,
    
    -- Tính tổng doanh thu cho giao dịch này
    t.amount * t.quantity AS total_revenue,
    
    -- Số lượng giao dịch (1 cho mỗi record)
    1 AS transaction_count,
    
    -- Metadata: thời điểm xử lý (UTC)
    CURRENT_TIMESTAMP AS processed_at,
    
    -- Ngày xử lý theo giờ Vietnam
    DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS processing_date_vn
    
FROM lakehouse.demo.transactions_source t
WHERE 
    -- Chỉ xử lý dữ liệu chưa được process
    NOT EXISTS (
        SELECT 1 
        FROM lakehouse.demo.transactions_processed p
        WHERE p.transaction_id = t.transaction_id
    );


-- =====================================================
-- PHẦN 2: ETL TỔNG HỢP - DAILY SUMMARY
-- =====================================================
-- Tạo bảng tổng hợp theo ngày (theo timezone Vietnam)

INSERT INTO lakehouse.demo.daily_summary_vn
SELECT 
    -- Ngày kinh doanh theo giờ Vietnam
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS business_date_vn,
    
    -- Tổng số giao dịch
    COUNT(*) AS total_transactions,
    
    -- Tổng doanh thu
    SUM(amount * quantity) AS total_revenue,
    
    -- Doanh thu trung bình mỗi giao dịch
    AVG(amount * quantity) AS avg_transaction_amount,
    
    -- Số giao dịch trong giờ hành chính (8h-17h VN time)
    SUM(CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN 1 
        ELSE 0 
    END) AS transactions_business_hours,
    
    -- Số giao dịch ngoài giờ hành chính
    SUM(CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') NOT BETWEEN 8 AND 17 
        THEN 1 
        ELSE 0 
    END) AS transactions_after_hours,
    
    -- Số khách hàng unique
    COUNT(DISTINCT customer_id) AS unique_customers,
    
    -- Thời gian giao dịch đầu tiên trong ngày (theo giờ VN)
    CAST(MIN(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS VARCHAR) AS first_transaction_time_vn,
    
    -- Thời gian giao dịch cuối cùng trong ngày (theo giờ VN)
    CAST(MAX(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS VARCHAR) AS last_transaction_time_vn,
    
    -- Thời điểm tạo record tổng hợp
    CURRENT_TIMESTAMP AS created_at
    
FROM lakehouse.demo.transactions_source
GROUP BY DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh');


-- =====================================================
-- PHẦN 3: CÁC QUERY PHÂN TÍCH HỮU ÍCH
-- =====================================================

-- Query 1: Phân tích giao dịch theo giờ trong ngày (VN timezone)
-- -----------------------------------------------------
SELECT 
    HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_of_day_vn,
    COUNT(*) AS transaction_count,
    SUM(amount * quantity) AS total_revenue,
    AVG(amount * quantity) AS avg_revenue,
    COUNT(DISTINCT customer_id) AS unique_customers,
    CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN 'Giờ hành chính'
        ELSE 'Ngoài giờ'
    END AS period_type
FROM lakehouse.demo.transactions_source
GROUP BY HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY hour_of_day_vn;


-- Query 2: So sánh timestamp UTC vs VN timezone
-- -----------------------------------------------------
SELECT 
    transaction_id,
    customer_id,
    amount,
    
    -- Timestamp gốc (UTC)
    transaction_time AS utc_time,
    
    -- Convert sang VN timezone
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    
    -- Format ngày giờ dễ đọc
    FORMAT_DATETIME(transaction_time, 'yyyy-MM-dd HH:mm:ss') AS utc_formatted,
    FORMAT_DATETIME(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh', 'yyyy-MM-dd HH:mm:ss') AS vn_formatted,
    
    -- Phân loại theo ngày (có thể khác nhau giữa UTC và VN)
    DATE(transaction_time) AS date_utc,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    
    -- Check xem có bị lệch ngày không
    CASE 
        WHEN DATE(transaction_time) != DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
        THEN 'KHÁC NGÀY'
        ELSE 'CÙNG NGÀY'
    END AS date_shift_status
    
FROM lakehouse.demo.transactions_source
ORDER BY transaction_time;


-- Query 3: Phân tích theo ngày làm việc vs cuối tuần (VN timezone)
-- -----------------------------------------------------
SELECT 
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS business_date_vn,
    
    -- Xác định ngày trong tuần (1=Monday, 7=Sunday)
    DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_of_week,
    
    -- Phân loại ngày
    CASE 
        WHEN DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') IN (6, 7)
        THEN 'Cuối tuần'
        ELSE 'Ngày làm việc'
    END AS day_type,
    
    COUNT(*) AS total_transactions,
    SUM(amount * quantity) AS total_revenue,
    AVG(amount * quantity) AS avg_transaction_value,
    
    -- Thống kê theo giờ hành chính
    SUM(CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN amount * quantity
        ELSE 0
    END) AS revenue_business_hours,
    
    SUM(CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') NOT BETWEEN 8 AND 17 
        THEN amount * quantity
        ELSE 0
    END) AS revenue_after_hours
    
FROM lakehouse.demo.transactions_source
GROUP BY 
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh'),
    DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY business_date_vn;


-- Query 4: Tìm các giao dịch xảy ra trong khung giờ vàng (9h-11h và 14h-16h VN time)
-- -----------------------------------------------------
WITH transactions_with_vn_time AS (
    SELECT 
        *,
        HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
        DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn
    FROM lakehouse.demo.transactions_source
)
SELECT 
    transaction_id,
    customer_id,
    amount,
    quantity,
    date_vn,
    hour_vn,
    CASE 
        WHEN hour_vn BETWEEN 9 AND 11 THEN 'Khung giờ vàng sáng'
        WHEN hour_vn BETWEEN 14 AND 16 THEN 'Khung giờ vàng chiều'
        WHEN hour_vn BETWEEN 8 AND 17 THEN 'Giờ hành chính khác'
        ELSE 'Ngoài giờ hành chính'
    END AS time_slot,
    amount * quantity AS total_value
FROM transactions_with_vn_time
ORDER BY date_vn, hour_vn;


-- Query 5: Tổng hợp theo tuần (VN timezone)
-- -----------------------------------------------------
SELECT 
    -- Lấy tuần trong năm theo VN timezone
    YEAR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS year_vn,
    WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS week_vn,
    
    -- Ngày đầu tuần và cuối tuần
    MIN(DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')) AS week_start,
    MAX(DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')) AS week_end,
    
    COUNT(*) AS total_transactions,
    SUM(amount * quantity) AS total_revenue,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(DISTINCT product_id) AS unique_products,
    
    -- Ngày có doanh thu cao nhất trong tuần
    MAX(amount * quantity) AS max_transaction_value,
    MIN(amount * quantity) AS min_transaction_value
    
FROM lakehouse.demo.transactions_source
GROUP BY 
    YEAR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh'),
    WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY year_vn, week_vn;


-- =====================================================
-- PHẦN 4: INCREMENTAL LOAD PATTERN
-- =====================================================
-- Pattern để load dữ liệu incremental dựa trên timezone

-- Tạo view để dễ dàng query dữ liệu theo VN timezone
CREATE OR REPLACE VIEW lakehouse.demo.v_transactions_vn AS
SELECT 
    transaction_id,
    customer_id,
    product_id,
    amount,
    quantity,
    transaction_time AS transaction_time_utc,
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS transaction_time_vn,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS transaction_date_vn,
    HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS transaction_hour_vn,
    DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_of_week_vn,
    CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN true
        ELSE false
    END AS is_business_hours,
    CASE 
        WHEN DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') IN (6, 7)
        THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    created_at,
    updated_at
FROM lakehouse.demo.transactions_source;


-- Example: Load dữ liệu của ngày hôm qua (theo VN timezone)
-- Chú ý: Phải convert sang UTC để filter đúng
WITH vn_yesterday AS (
    SELECT DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1' DAY AS target_date
)
SELECT * 
FROM lakehouse.demo.v_transactions_vn
WHERE transaction_date_vn = (SELECT target_date FROM vn_yesterday);


-- Example: Load dữ liệu của tuần hiện tại (theo VN timezone)
WITH vn_current_week AS (
    SELECT 
        YEAR(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS current_year,
        WEEK(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS current_week
)
SELECT * 
FROM lakehouse.demo.v_transactions_vn
WHERE 
    YEAR(transaction_time_vn) = (SELECT current_year FROM vn_current_week)
    AND WEEK(transaction_time_vn) = (SELECT current_week FROM vn_current_week);
