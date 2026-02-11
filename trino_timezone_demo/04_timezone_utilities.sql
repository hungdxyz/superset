-- =====================================================
-- TIMEZONE UTILITY FUNCTIONS & PATTERNS
-- Các hàm và pattern hữu ích khi làm việc với timezone
-- =====================================================

-- =====================================================
-- 1. CHUYỂN ĐỔI TIMEZONE CƠ BẢN
-- =====================================================

-- Convert timestamp từ UTC sang Asia/Ho_Chi_Minh
SELECT 
    TIMESTAMP '2024-02-10 15:30:00' AS utc_time,
    TIMESTAMP '2024-02-10 15:30:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time;
-- Result: 2024-02-10 15:30:00 UTC = 2024-02-10 22:30:00 VN (UTC+7)

-- Convert timestamp từ chuỗi với timezone cụ thể
SELECT 
    -- Parse chuỗi thành timestamp với timezone
    FROM_ISO8601_TIMESTAMP('2024-02-10T15:30:00+07:00') AS parsed_with_tz,
    
    -- Lấy timestamp UTC
    FROM_ISO8601_TIMESTAMP('2024-02-10T15:30:00Z') AS utc_timestamp;


-- =====================================================
-- 2. LẤY THÔNG TIN TIMESTAMP THEO TIMEZONE
-- =====================================================

WITH sample_data AS (
    SELECT TIMESTAMP '2024-02-10 15:30:45.123456' AS ts_utc
)
SELECT 
    ts_utc,
    ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh' AS ts_vn,
    
    -- Lấy các component theo VN timezone
    YEAR(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS year_vn,
    MONTH(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS month_vn,
    DAY(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_vn,
    HOUR(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    MINUTE(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS minute_vn,
    SECOND(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS second_vn,
    
    -- Lấy ngày
    DATE(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    
    -- Lấy ngày trong tuần (1=Monday, 7=Sunday)
    DAY_OF_WEEK(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_of_week_vn,
    
    -- Lấy ngày trong năm
    DAY_OF_YEAR(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_of_year_vn,
    
    -- Lấy tuần trong năm
    WEEK(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS week_of_year_vn,
    
    -- Lấy quý
    QUARTER(ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh') AS quarter_vn
FROM sample_data;


-- =====================================================
-- 3. FORMAT TIMESTAMP THEO NHIỀU CÁCH
-- =====================================================

WITH sample_data AS (
    SELECT TIMESTAMP '2024-02-10 15:30:45.123456' AS ts_utc
)
SELECT 
    -- Format cơ bản
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'yyyy-MM-dd HH:mm:ss'
    ) AS format_basic,
    
    -- Format với ngày tháng Việt Nam
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'dd/MM/yyyy HH:mm:ss'
    ) AS format_vn_style,
    
    -- Format ISO 8601
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'yyyy-MM-dd''T''HH:mm:ss'
    ) AS format_iso,
    
    -- Format với tên tháng
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'dd MMM yyyy HH:mm'
    ) AS format_with_month_name,
    
    -- Chỉ lấy ngày
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'yyyy-MM-dd'
    ) AS date_only,
    
    -- Chỉ lấy giờ
    FORMAT_DATETIME(
        ts_utc AT TIME ZONE 'Asia/Ho_Chi_Minh', 
        'HH:mm:ss'
    ) AS time_only
FROM sample_data;


-- =====================================================
-- 4. XỬ LÝ KHOẢNG THỜI GIAN (DATE RANGES)
-- =====================================================

-- Lấy dữ liệu của hôm nay (theo VN timezone)
WITH today_vn AS (
    SELECT DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS today
)
SELECT *
FROM lakehouse.demo.transactions_source
WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = (SELECT today FROM today_vn);


-- Lấy dữ liệu của 7 ngày qua (theo VN timezone)
WITH date_range AS (
    SELECT 
        DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '7' DAY AS start_date,
        DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS end_date
)
SELECT *
FROM lakehouse.demo.transactions_source
WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') 
    BETWEEN (SELECT start_date FROM date_range) 
    AND (SELECT end_date FROM date_range);


-- Lấy dữ liệu của tháng hiện tại (theo VN timezone)
WITH current_month AS (
    SELECT 
        YEAR(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS year,
        MONTH(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS month
)
SELECT *
FROM lakehouse.demo.transactions_source
WHERE 
    YEAR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = (SELECT year FROM current_month)
    AND MONTH(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = (SELECT month FROM current_month);


-- =====================================================
-- 5. SO SÁNH UTC VÀ LOCAL TIMEZONE
-- =====================================================

-- Tìm các record bị lệch ngày giữa UTC và VN
SELECT 
    transaction_id,
    transaction_time AS utc_time,
    DATE(transaction_time) AS date_utc,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    CASE 
        WHEN DATE(transaction_time) < DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
        THEN 'VN is NEXT day'
        WHEN DATE(transaction_time) > DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
        THEN 'VN is PREVIOUS day'
        ELSE 'Same day'
    END AS date_difference
FROM lakehouse.demo.transactions_source
WHERE DATE(transaction_time) != DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY transaction_time;


-- =====================================================
-- 6. PHÂN TÍCH THEO KHUNG GIỜ (TIME BUCKETS)
-- =====================================================

-- Nhóm giao dịch theo khung giờ (theo VN timezone)
WITH hourly_buckets AS (
    SELECT 
        transaction_id,
        amount,
        quantity,
        HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
        -- Tạo label cho khung giờ
        CASE 
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 0 AND 5 THEN '00:00-05:59 (Đêm khuya)'
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 6 AND 8 THEN '06:00-08:59 (Sáng sớm)'
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 9 AND 11 THEN '09:00-11:59 (Buổi sáng)'
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 12 AND 13 THEN '12:00-13:59 (Giờ trưa)'
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 14 AND 17 THEN '14:00-17:59 (Buổi chiều)'
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 18 AND 20 THEN '18:00-20:59 (Buổi tối)'
            ELSE '21:00-23:59 (Tối muộn)'
        END AS time_bucket
    FROM lakehouse.demo.transactions_source
)
SELECT 
    time_bucket,
    COUNT(*) AS transaction_count,
    SUM(amount * quantity) AS total_revenue,
    AVG(amount * quantity) AS avg_revenue,
    MIN(amount * quantity) AS min_revenue,
    MAX(amount * quantity) AS max_revenue
FROM hourly_buckets
GROUP BY time_bucket
ORDER BY MIN(hour_vn);


-- =====================================================
-- 7. TÍNH TOÁN SLA & PERFORMANCE METRICS
-- =====================================================

-- Tính response time trong business hours
WITH transaction_metrics AS (
    SELECT 
        transaction_id,
        customer_id,
        transaction_time,
        created_at,
        -- Tính khoảng thời gian từ lúc tạo đến lúc xử lý (giây)
        DATE_DIFF('second', transaction_time, created_at) AS processing_seconds,
        -- Check xem có trong business hours không
        CASE 
            WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
            THEN true
            ELSE false
        END AS is_business_hours
    FROM lakehouse.demo.transactions_source
)
SELECT 
    is_business_hours,
    COUNT(*) AS transaction_count,
    AVG(processing_seconds) AS avg_processing_time_sec,
    MAX(processing_seconds) AS max_processing_time_sec,
    MIN(processing_seconds) AS min_processing_time_sec,
    -- Count transactions processed within SLA (giả sử SLA là 60 giây)
    SUM(CASE WHEN processing_seconds <= 60 THEN 1 ELSE 0 END) AS within_sla,
    -- SLA compliance rate
    ROUND(
        100.0 * SUM(CASE WHEN processing_seconds <= 60 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS sla_compliance_rate
FROM transaction_metrics
GROUP BY is_business_hours;


-- =====================================================
-- 8. CALENDAR TABLE - TẠO BẢNG LỊCH
-- =====================================================

-- Tạo bảng calendar để hỗ trợ phân tích
DROP TABLE IF EXISTS lakehouse.demo.calendar_vn;

CREATE TABLE lakehouse.demo.calendar_vn AS
WITH RECURSIVE date_series AS (
    -- Start date
    SELECT DATE '2024-01-01' AS calendar_date
    
    UNION ALL
    
    -- Generate next dates
    SELECT calendar_date + INTERVAL '1' DAY
    FROM date_series
    WHERE calendar_date < DATE '2024-12-31'
)
SELECT 
    calendar_date,
    YEAR(calendar_date) AS year,
    MONTH(calendar_date) AS month,
    DAY(calendar_date) AS day,
    QUARTER(calendar_date) AS quarter,
    DAY_OF_WEEK(calendar_date) AS day_of_week,
    WEEK(calendar_date) AS week_of_year,
    DAY_OF_YEAR(calendar_date) AS day_of_year,
    
    -- Vietnamese day names
    CASE DAY_OF_WEEK(calendar_date)
        WHEN 1 THEN 'Thứ Hai'
        WHEN 2 THEN 'Thứ Ba'
        WHEN 3 THEN 'Thứ Tư'
        WHEN 4 THEN 'Thứ Năm'
        WHEN 5 THEN 'Thứ Sáu'
        WHEN 6 THEN 'Thứ Bảy'
        WHEN 7 THEN 'Chủ Nhật'
    END AS day_name_vn,
    
    -- Is weekend
    CASE 
        WHEN DAY_OF_WEEK(calendar_date) IN (6, 7) THEN true
        ELSE false
    END AS is_weekend,
    
    -- Is business day (excluding weekends, can add holidays later)
    CASE 
        WHEN DAY_OF_WEEK(calendar_date) IN (6, 7) THEN false
        ELSE true
    END AS is_business_day,
    
    -- Month name
    CASE MONTH(calendar_date)
        WHEN 1 THEN 'Tháng Một'
        WHEN 2 THEN 'Tháng Hai'
        WHEN 3 THEN 'Tháng Ba'
        WHEN 4 THEN 'Tháng Tư'
        WHEN 5 THEN 'Tháng Năm'
        WHEN 6 THEN 'Tháng Sáu'
        WHEN 7 THEN 'Tháng Bảy'
        WHEN 8 THEN 'Tháng Tám'
        WHEN 9 THEN 'Tháng Chín'
        WHEN 10 THEN 'Tháng Mười'
        WHEN 11 THEN 'Tháng Mười Một'
        WHEN 12 THEN 'Tháng Mười Hai'
    END AS month_name_vn,
    
    -- First day of month
    DATE_TRUNC('month', calendar_date) AS first_day_of_month,
    
    -- Last day of month
    LAST_DAY_OF_MONTH(calendar_date) AS last_day_of_month
    
FROM date_series;


-- Use calendar table in analysis
SELECT 
    c.calendar_date,
    c.day_name_vn,
    c.is_weekend,
    COUNT(t.transaction_id) AS transaction_count,
    COALESCE(SUM(t.amount * t.quantity), 0) AS total_revenue
FROM lakehouse.demo.calendar_vn c
LEFT JOIN lakehouse.demo.transactions_source t
    ON DATE(t.transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = c.calendar_date
WHERE c.calendar_date BETWEEN DATE '2024-02-01' AND DATE '2024-02-29'
GROUP BY c.calendar_date, c.day_name_vn, c.is_weekend
ORDER BY c.calendar_date;


-- =====================================================
-- 9. ROLLING TIME WINDOWS
-- =====================================================

-- Rolling 7-day revenue (theo VN timezone)
WITH daily_revenue AS (
    SELECT 
        DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS business_date,
        SUM(amount * quantity) AS daily_revenue
    FROM lakehouse.demo.transactions_source
    GROUP BY DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
)
SELECT 
    business_date,
    daily_revenue,
    -- Rolling 7-day sum
    SUM(daily_revenue) OVER (
        ORDER BY business_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS rolling_7day_revenue,
    -- Rolling 7-day average
    AVG(daily_revenue) OVER (
        ORDER BY business_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS rolling_7day_avg
FROM daily_revenue
ORDER BY business_date;


-- =====================================================
-- 10. BEST PRACTICES & TIPS
-- =====================================================

/*
LƯU Ý QUAN TRỌNG KHI LÀM VIỆC VỚI TIMEZONE:

1. LUÔN LƯU TIMESTAMP THEO UTC trong database
   - Đảm bảo tính nhất quán
   - Tránh confusion khi có DST (Daylight Saving Time)
   - Dễ dàng convert sang bất kỳ timezone nào

2. CONVERT SANG LOCAL TIMEZONE CHỈ KHI CẦN THIẾT
   - Khi hiển thị cho user
   - Khi tính toán business logic phụ thuộc timezone
   - Khi làm báo cáo theo múi giờ địa phương

3. SỬ DỤNG PARTITION THEO DATE (LOCAL TIMEZONE)
   - Partition theo ngày kinh doanh (business date)
   - Giúp query performance tốt hơn
   - Dễ quản lý data retention

4. CÁCH XỬ LÝ INCREMENTAL LOAD
   - Filter dữ liệu dựa trên UTC timestamp
   - Nhưng group/aggregate theo local timezone
   - Cẩn thận với boundary cases (00:00:00 và 23:59:59)

5. TESTING
   - Test với các cases: đầu ngày, cuối ngày, midnight
   - Test với ngày lệch giữa UTC và local timezone
   - Test với các edge cases

6. DOCUMENTATION
   - Document rõ ràng timezone nào được sử dụng
   - Comment trong code khi có timezone conversion
   - Tạo view để encapsulate timezone logic

VÍ DỤ PATTERN TỐT:
*/

-- BAD: Mixing timezone logic everywhere
SELECT * 
FROM transactions 
WHERE DATE(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') = DATE '2024-02-10';

-- GOOD: Use view to encapsulate timezone logic
CREATE OR REPLACE VIEW v_transactions_vn AS
SELECT 
    *,
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS ts_vn,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn
FROM transactions;

-- Then use the view
SELECT * FROM v_transactions_vn WHERE date_vn = DATE '2024-02-10';
