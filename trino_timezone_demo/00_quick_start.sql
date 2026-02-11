-- =====================================================
-- QUICK START GUIDE
-- Chạy từng phần này để hiểu cách timezone hoạt động
-- =====================================================

-- =====================================================
-- PHẦN 1: HIỂU VỀ TIMEZONE CONVERSION
-- =====================================================

-- 1.1: Conversion cơ bản
SELECT 
    '--- TIMEZONE CONVERSION CƠ BẢN ---' AS section;

SELECT 
    TIMESTAMP '2024-02-10 00:00:00' AS utc_midnight,
    TIMESTAMP '2024-02-10 00:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    'Midnight UTC = 7am VN' AS note;

SELECT 
    TIMESTAMP '2024-02-10 15:30:00' AS utc_afternoon,
    TIMESTAMP '2024-02-10 15:30:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    '3:30pm UTC = 10:30pm VN' AS note;

-- 1.2: Lấy thời gian hiện tại ở các timezone
SELECT 
    '--- CURRENT TIME IN DIFFERENT TIMEZONES ---' AS section;

SELECT 
    CURRENT_TIMESTAMP AS current_utc,
    CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh' AS current_vn,
    CURRENT_TIMESTAMP AT TIME ZONE 'America/New_York' AS current_ny,
    CURRENT_TIMESTAMP AT TIME ZONE 'Europe/London' AS current_london;


-- =====================================================
-- PHẦN 2: DATE SHIFTING - HIỆN TƯỢNG LỆCH NGÀY
-- =====================================================

SELECT 
    '--- DATE SHIFTING EXAMPLES ---' AS section;

-- Case 1: Cùng ngày
SELECT 
    TIMESTAMP '2024-02-10 10:00:00' AS utc_time,
    TIMESTAMP '2024-02-10 10:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    DATE(TIMESTAMP '2024-02-10 10:00:00') AS date_utc,
    DATE(TIMESTAMP '2024-02-10 10:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    'Same Date' AS result;

-- Case 2: Ngày hôm sau (VN)
SELECT 
    TIMESTAMP '2024-02-10 18:00:00' AS utc_time,
    TIMESTAMP '2024-02-10 18:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    DATE(TIMESTAMP '2024-02-10 18:00:00') AS date_utc,
    DATE(TIMESTAMP '2024-02-10 18:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    'VN is NEXT day!' AS result;

-- Case 3: Critical hours (17:00-23:59 UTC = next day in VN)
WITH critical_hours AS (
    SELECT sequence(0, 23) AS hours
)
SELECT 
    h AS hour_utc,
    TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h AS utc_time,
    (TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    HOUR((TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    DATE(TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) AS date_utc,
    DATE((TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    CASE 
        WHEN DATE(TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) 
            != DATE((TIMESTAMP '2024-02-10 00:00:00' + INTERVAL '1' HOUR * h) AT TIME ZONE 'Asia/Ho_Chi_Minh')
        THEN '⚠️  DATE SHIFTED'
        ELSE '✓ Same date'
    END AS status
FROM UNNEST(sequence(0, 23)) AS t(h)
ORDER BY h;


-- =====================================================
-- PHẦN 3: EXTRACT DATE/TIME COMPONENTS
-- =====================================================

SELECT 
    '--- EXTRACTING DATE/TIME COMPONENTS ---' AS section;

WITH sample AS (
    SELECT TIMESTAMP '2024-02-10 15:30:45' AS ts
)
SELECT 
    ts AS original_utc,
    ts AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    
    -- Date components (VN timezone)
    YEAR(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS year_vn,
    MONTH(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS month_vn,
    DAY(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_vn,
    
    -- Time components (VN timezone)
    HOUR(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    MINUTE(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS minute_vn,
    SECOND(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS second_vn,
    
    -- Other useful components
    DAY_OF_WEEK(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS day_of_week_vn,  -- 1=Mon, 7=Sun
    WEEK(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS week_of_year_vn,
    QUARTER(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS quarter_vn
FROM sample;


-- =====================================================
-- PHẦN 4: BUSINESS LOGIC EXAMPLES
-- =====================================================

SELECT 
    '--- BUSINESS HOURS DETECTION ---' AS section;

-- Phát hiện giờ hành chính (8am - 5pm VN time)
WITH sample_times AS (
    SELECT * FROM (VALUES
        (TIMESTAMP '2024-02-10 01:00:00', 'Early morning UTC'),
        (TIMESTAMP '2024-02-10 02:30:00', 'Morning UTC'),
        (TIMESTAMP '2024-02-10 08:00:00', 'Afternoon UTC'),
        (TIMESTAMP '2024-02-10 14:00:00', 'Evening UTC'),
        (TIMESTAMP '2024-02-10 20:00:00', 'Night UTC')
    ) AS t(ts, description)
)
SELECT 
    description,
    ts AS utc_time,
    ts AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    HOUR(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    CASE 
        WHEN HOUR(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN '✓ Business Hours'
        WHEN HOUR(ts AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 0 AND 7
        THEN 'Early Morning'
        ELSE 'After Hours'
    END AS time_category
FROM sample_times;


-- =====================================================
-- PHẦN 5: DATE FILTERING - ĐÚNG VÀ SAI
-- =====================================================

SELECT 
    '--- DATE FILTERING EXAMPLES ---' AS section;

-- Giả sử chúng ta có một transaction vào lúc 23:00 UTC ngày 10/2
WITH sample_transaction AS (
    SELECT 
        'TXN001' AS id,
        TIMESTAMP '2024-02-10 23:00:00' AS transaction_time
)
SELECT 
    '=== TRANSACTION INFO ===' AS section,
    id,
    transaction_time AS utc_time,
    DATE(transaction_time) AS date_utc,
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn
FROM sample_transaction

UNION ALL

-- ❌ CÁCH SAI: Filter theo UTC date
SELECT 
    '❌ WRONG: WHERE DATE(utc) = 2024-02-10' AS section,
    id,
    transaction_time,
    DATE(transaction_time),
    NULL,
    NULL
FROM sample_transaction
WHERE DATE(transaction_time) = DATE '2024-02-10'  -- Sẽ tìm thấy

UNION ALL

SELECT 
    '❌ WRONG: WHERE DATE(utc) = 2024-02-11' AS section,
    id,
    transaction_time,
    DATE(transaction_time),
    NULL,
    NULL
FROM sample_transaction
WHERE DATE(transaction_time) = DATE '2024-02-11'  -- KHÔNG tìm thấy

UNION ALL

-- ✅ CÁCH ĐÚNG: Filter theo VN date
SELECT 
    '✓ CORRECT: WHERE DATE(vn) = 2024-02-11' AS section,
    id,
    transaction_time,
    DATE(transaction_time),
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh',
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
FROM sample_transaction
WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = DATE '2024-02-11';  -- Sẽ tìm thấy!


-- =====================================================
-- PHẦN 6: AGGREGATION BY DATE (VN TIMEZONE)
-- =====================================================

SELECT 
    '--- AGGREGATION EXAMPLES ---' AS section;

-- Tạo dữ liệu mẫu spanning multiple days
WITH sample_data AS (
    SELECT * FROM (VALUES
        (TIMESTAMP '2024-02-10 02:00:00', 100.00),  -- 9am VN, Feb 10
        (TIMESTAMP '2024-02-10 08:00:00', 200.00),  -- 3pm VN, Feb 10
        (TIMESTAMP '2024-02-10 18:00:00', 150.00),  -- 1am VN, Feb 11 (NEXT DAY!)
        (TIMESTAMP '2024-02-11 02:00:00', 300.00),  -- 9am VN, Feb 11
        (TIMESTAMP '2024-02-11 18:00:00', 250.00)   -- 1am VN, Feb 12 (NEXT DAY!)
    ) AS t(transaction_time, amount)
)
SELECT 
    DATE(transaction_time) AS date_utc,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount
FROM sample_data
GROUP BY 
    DATE(transaction_time),
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY date_utc;

-- So sánh: Group by UTC vs VN date
SELECT 
    '--- GROUP BY UTC DATE ---' AS method,
    DATE(transaction_time) AS business_date,
    COUNT(*) AS count,
    SUM(amount) AS total
FROM (
    SELECT * FROM (VALUES
        (TIMESTAMP '2024-02-10 02:00:00', 100.00),
        (TIMESTAMP '2024-02-10 18:00:00', 150.00),
        (TIMESTAMP '2024-02-11 02:00:00', 300.00)
    ) AS t(transaction_time, amount)
) data
GROUP BY DATE(transaction_time)

UNION ALL

SELECT 
    '--- GROUP BY VN DATE ---' AS method,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS business_date,
    COUNT(*) AS count,
    SUM(amount) AS total
FROM (
    SELECT * FROM (VALUES
        (TIMESTAMP '2024-02-10 02:00:00', 100.00),
        (TIMESTAMP '2024-02-10 18:00:00', 150.00),
        (TIMESTAMP '2024-02-11 02:00:00', 300.00)
    ) AS t(transaction_time, amount)
) data
GROUP BY DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')

ORDER BY method, business_date;


-- =====================================================
-- PHẦN 7: FORMATTING TIMESTAMPS
-- =====================================================

SELECT 
    '--- TIMESTAMP FORMATTING ---' AS section;

WITH sample AS (
    SELECT TIMESTAMP '2024-02-10 15:30:45' AS ts
)
SELECT 
    ts AS original,
    ts AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    
    -- Different formats
    FORMAT_DATETIME(ts AT TIME ZONE 'Asia/Ho_Chi_Minh', 'yyyy-MM-dd HH:mm:ss') AS iso_format,
    FORMAT_DATETIME(ts AT TIME ZONE 'Asia/Ho_Chi_Minh', 'dd/MM/yyyy HH:mm') AS vn_format,
    FORMAT_DATETIME(ts AT TIME ZONE 'Asia/Ho_Chi_Minh', 'EEEE, dd MMMM yyyy HH:mm:ss') AS full_format,
    FORMAT_DATETIME(ts AT TIME ZONE 'Asia/Ho_Chi_Minh', 'yyyy-MM-dd') AS date_only,
    FORMAT_DATETIME(ts AT TIME ZONE 'Asia/Ho_Chi_Minh', 'HH:mm:ss') AS time_only
FROM sample;


-- =====================================================
-- PHẦN 8: COMMON QUERIES YOU'LL NEED
-- =====================================================

SELECT 
    '--- USEFUL QUERY PATTERNS ---' AS section;

-- Pattern 1: Get today's transactions (VN timezone)
SELECT 
    'Today in VN' AS period,
    DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn;

-- Pattern 2: Get yesterday's transactions (VN timezone)
SELECT 
    'Yesterday in VN' AS period,
    DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1' DAY AS date_vn;

-- Pattern 3: Get last 7 days range (VN timezone)
SELECT 
    'Last 7 days in VN' AS period,
    DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '7' DAY AS start_date,
    DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS end_date;

-- Pattern 4: Get current month (VN timezone)
SELECT 
    'Current month in VN' AS period,
    YEAR(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS year,
    MONTH(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS month;

-- Pattern 5: Is it currently business hours in VN?
SELECT 
    CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh' AS current_vn_time,
    HOUR(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS current_hour_vn,
    CASE 
        WHEN HOUR(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN 'YES - Business Hours'
        ELSE 'NO - After Hours'
    END AS is_business_hours;


-- =====================================================
-- PHẦN 9: VALIDATION QUERIES
-- =====================================================

SELECT 
    '--- VALIDATION CHECKS ---' AS section;

-- Check 1: Verify timezone offset
SELECT 
    'Timezone Offset Check' AS check_name,
    TIMESTAMP '2024-02-10 12:00:00' AS utc_noon,
    TIMESTAMP '2024-02-10 12:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    HOUR(TIMESTAMP '2024-02-10 12:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') AS expected_19,
    CASE 
        WHEN HOUR(TIMESTAMP '2024-02-10 12:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') = 19
        THEN '✓ PASS'
        ELSE '✗ FAIL'
    END AS result;

-- Check 2: Verify date shifting at 17:00 UTC
SELECT 
    'Date Shift Check' AS check_name,
    TIMESTAMP '2024-02-10 17:00:00' AS utc_time,
    DATE(TIMESTAMP '2024-02-10 17:00:00') AS utc_date,
    DATE(TIMESTAMP '2024-02-10 17:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') AS vn_date,
    CASE 
        WHEN DATE(TIMESTAMP '2024-02-10 17:00:00') 
            != DATE(TIMESTAMP '2024-02-10 17:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh')
        THEN '✓ PASS - Dates are different'
        ELSE '✗ FAIL - Should be different dates'
    END AS result;


-- =====================================================
-- TÓM TẮT CÁC ĐIỂM QUAN TRỌNG
-- =====================================================

SELECT '
╔════════════════════════════════════════════════════════════════╗
║                    KEY TAKEAWAYS                               ║
╠════════════════════════════════════════════════════════════════╣
║                                                                ║
║  1. LUÔN LƯU UTC trong database                                ║
║     ✓ transaction_time TIMESTAMP (UTC)                         ║
║                                                                ║
║  2. CONVERT sang VN timezone khi cần                           ║
║     ✓ transaction_time AT TIME ZONE ''Asia/Ho_Chi_Minh''      ║
║                                                                ║
║  3. CẨN THẬN với Date Shifting                                 ║
║     ⚠️  17:00-23:59 UTC = ngày hôm sau ở VN                    ║
║                                                                ║
║  4. FILTER theo đúng timezone                                  ║
║     ✓ WHERE DATE(ts AT TIME ZONE ''Asia/Ho_Chi_Minh'') = ...  ║
║     ✗ WHERE DATE(ts) = ...  (SAI!)                             ║
║                                                                ║
║  5. GROUP BY theo business timezone                            ║
║     ✓ GROUP BY DATE(ts AT TIME ZONE ''Asia/Ho_Chi_Minh'')     ║
║                                                                ║
║  6. SỬ DỤNG VIEW để encapsulate logic                          ║
║     ✓ CREATE VIEW v_transactions_vn AS ...                     ║
║                                                                ║
╚════════════════════════════════════════════════════════════════╝
' AS summary;
