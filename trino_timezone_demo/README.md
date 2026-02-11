# Trino Iceberg Timestamp Demo - UTC Storage với Asia/Ho_Chi_Minh Timezone Processing

## Tổng quan

Demo này mô phỏng cách xử lý timestamp trong Trino Iceberg lakehouse, trong đó:
- **Dữ liệu được lưu trữ theo UTC** (bắt buộc trong Iceberg)
- **Xử lý và phân tích theo timezone Asia/Ho_Chi_Minh** (UTC+7)

## Cấu trúc thư mục

```
trino_timezone_demo/
├── README.md                          # Tài liệu này
├── 01_ddl_create_tables.sql          # DDL tạo các bảng
├── 02_insert_fake_data.sql           # Insert dữ liệu mẫu
├── 03_etl_process_with_timezone.sql  # Script ETL xử lý timezone
└── 04_timezone_utilities.sql         # Các utility functions và patterns
```

## Kiến trúc dữ liệu

### 1. Bảng nguồn (Source Table)
**`lakehouse.demo.transactions_source`**
- Lưu trữ dữ liệu giao dịch thô
- Timestamp luôn ở định dạng UTC
- Partition theo `day(transaction_time)`

### 2. Bảng đích (Destination Table)
**`lakehouse.demo.transactions_processed`**
- Dữ liệu đã được xử lý với timezone conversion
- Có thêm các cột tính toán theo giờ Vietnam
- Partition theo `transaction_date_vn`

### 3. Bảng tổng hợp (Summary Table)
**`lakehouse.demo.daily_summary_vn`**
- Tổng hợp dữ liệu theo ngày (theo giờ VN)
- Phân tích giờ hành chính vs ngoài giờ

### 4. Bảng dimension
**`lakehouse.demo.customers`**
- Thông tin khách hàng

## Hướng dẫn sử dụng

### Bước 1: Tạo bảng
```bash
trino -f 01_ddl_create_tables.sql
```

Script này sẽ tạo:
- Schema `lakehouse.demo`
- 4 bảng chính: `transactions_source`, `transactions_processed`, `daily_summary_vn`, `customers`

### Bước 2: Insert dữ liệu mẫu
```bash
trino -f 02_insert_fake_data.sql
```

Script này sẽ:
- Insert 5 customers
- Insert 20 transactions từ ngày 2024-02-10 đến 2024-02-13
- Bao gồm giao dịch trong và ngoài giờ hành chính

### Bước 3: Chạy ETL process
```bash
trino -f 03_etl_process_with_timezone.sql
```

Script này sẽ:
- Load dữ liệu từ `transactions_source` sang `transactions_processed`
- Tính toán các metrics theo timezone Vietnam
- Tạo bảng tổng hợp theo ngày
- Chạy các query phân tích mẫu

### Bước 4: Sử dụng utilities
```bash
trino -f 04_timezone_utilities.sql
```

File này chứa:
- Các pattern xử lý timezone phổ biến
- Calendar table
- Best practices
- Examples

## Các khái niệm quan trọng

### 1. Timezone Conversion

**Cú pháp cơ bản:**
```sql
-- Convert UTC sang Vietnam timezone
SELECT transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time
FROM transactions_source;
```

**Ví dụ:**
- UTC: 2024-02-10 15:30:00
- VN Time: 2024-02-10 22:30:00 (UTC + 7 giờ)

### 2. Date Shifting

⚠️ **Lưu ý quan trọng**: Khi convert timezone, có thể xảy ra hiện tượng lệch ngày!

**Ví dụ:**
```sql
-- Giao dịch lúc 23:30 UTC
UTC Time:    2024-02-10 23:30:00
VN Time:     2024-02-11 06:30:00  -- Đã sang ngày hôm sau!

UTC Date:    2024-02-10
VN Date:     2024-02-11            -- KHÁC NGÀY!
```

**Vì vậy, khi partition/group theo ngày, PHẢI dùng:**
```sql
DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
```

### 3. Business Hours Logic

Giờ hành chính: 8:00 - 17:00 (theo giờ VN)

```sql
SELECT 
    CASE 
        WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
        THEN 'Business Hours'
        ELSE 'After Hours'
    END AS time_category
FROM transactions_source;
```

## Các query hữu ích

### 1. So sánh UTC vs VN Time
```sql
SELECT 
    transaction_id,
    transaction_time AS utc_time,
    transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn_time,
    DATE(transaction_time) AS date_utc,
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn
FROM lakehouse.demo.transactions_source;
```

### 2. Tổng hợp theo giờ trong ngày (VN timezone)
```sql
SELECT 
    HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
    COUNT(*) AS transaction_count,
    SUM(amount * quantity) AS total_revenue
FROM lakehouse.demo.transactions_source
GROUP BY HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
ORDER BY hour_vn;
```

### 3. Phân tích theo ngày làm việc vs cuối tuần
```sql
SELECT 
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
    CASE 
        WHEN DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') IN (6, 7)
        THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    COUNT(*) AS transaction_count,
    SUM(amount * quantity) AS total_revenue
FROM lakehouse.demo.transactions_source
GROUP BY 
    DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh'),
    DAY_OF_WEEK(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh');
```

### 4. Incremental load - Dữ liệu hôm nay (theo VN timezone)
```sql
WITH today_vn AS (
    SELECT DATE(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS today
)
SELECT *
FROM lakehouse.demo.transactions_source
WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = (
    SELECT today FROM today_vn
);
```

## Best Practices

### ✅ DO (NÊN LÀM)

1. **Luôn lưu timestamp theo UTC trong database**
   ```sql
   CREATE TABLE transactions (
       transaction_time TIMESTAMP(6)  -- UTC
   );
   ```

2. **Convert sang local timezone chỉ khi cần thiết**
   ```sql
   -- Khi hiển thị hoặc tính toán business logic
   SELECT transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS display_time
   ```

3. **Sử dụng view để encapsulate timezone logic**
   ```sql
   CREATE VIEW v_transactions_vn AS
   SELECT 
       *,
       transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh' AS ts_vn,
       DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn
   FROM transactions;
   ```

4. **Partition theo business date (local timezone)**
   ```sql
   CREATE TABLE ... 
   WITH (partitioning = ARRAY['transaction_date_vn'])
   ```

5. **Comment rõ ràng về timezone**
   ```sql
   COMMENT ON COLUMN transactions.transaction_time IS 
   'Transaction timestamp in UTC. Convert to Asia/Ho_Chi_Minh for display.';
   ```

### ❌ DON'T (KHÔNG NÊN)

1. **Không lưu timezone khác nhau trong cùng table**
   ```sql
   -- BAD: Confusing và khó maintain
   CREATE TABLE transactions (
       created_at TIMESTAMP,      -- Some in UTC, some in VN time???
       updated_at TIMESTAMP       -- What timezone is this???
   );
   ```

2. **Không hardcode timezone string ở nhiều nơi**
   ```sql
   -- BAD: Lặp lại timezone string nhiều lần
   SELECT ts AT TIME ZONE 'Asia/Ho_Chi_Minh' ... -- ở 100 chỗ!
   
   -- GOOD: Dùng view
   SELECT ts_vn FROM v_transactions_vn
   ```

3. **Không quên xử lý edge cases**
   ```sql
   -- BAD: Có thể miss data vì date shifting
   WHERE DATE(transaction_time) = '2024-02-10'
   
   -- GOOD: Convert đúng timezone
   WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = '2024-02-10'
   ```

## Testing & Validation

### Test Cases quan trọng

1. **Test timezone conversion**
   ```sql
   -- Verify 7 giờ chênh lệch
   SELECT 
       TIMESTAMP '2024-02-10 15:00:00' AS utc,
       TIMESTAMP '2024-02-10 15:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh' AS vn,
       -- Should be 22:00:00
       HOUR(TIMESTAMP '2024-02-10 15:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn
   ```

2. **Test date shifting**
   ```sql
   -- Verify transactions near midnight
   SELECT 
       transaction_time,
       DATE(transaction_time) AS date_utc,
       DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date_vn,
       CASE 
           WHEN DATE(transaction_time) != DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh')
           THEN 'DATE SHIFTED'
           ELSE 'SAME DATE'
       END AS status
   FROM transactions_source
   WHERE HOUR(transaction_time) IN (16, 17, 23, 0, 1)  -- Critical hours
   ```

3. **Test business hours logic**
   ```sql
   -- Verify business hours calculation
   SELECT 
       HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') AS hour_vn,
       CASE 
           WHEN HOUR(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') BETWEEN 8 AND 17 
           THEN true 
           ELSE false 
       END AS is_business_hours
   FROM transactions_source
   ORDER BY hour_vn
   ```

## Troubleshooting

### Vấn đề 1: Dữ liệu bị thiếu khi query theo ngày

**Nguyên nhân**: Không convert timezone khi filter theo date

**Giải pháp**:
```sql
-- WRONG
WHERE DATE(transaction_time) = DATE '2024-02-10'

-- CORRECT
WHERE DATE(transaction_time AT TIME ZONE 'Asia/Ho_Chi_Minh') = DATE '2024-02-10'
```

### Vấn đề 2: Partition pruning không hoạt động

**Nguyên nhân**: Partition column và filter condition không khớp

**Giải pháp**: Đảm bảo partition theo cùng timezone logic với filter
```sql
-- Table partitioned by transaction_date_vn
-- So query should use:
WHERE transaction_date_vn = DATE '2024-02-10'
-- NOT:
WHERE DATE(transaction_time) = DATE '2024-02-10'
```

### Vấn đề 3: Performance chậm do timezone conversion

**Giải pháp**: 
1. Pre-compute timezone-converted columns
2. Sử dụng materialized views
3. Partition theo local timezone date

## Tài liệu tham khảo

- [Trino Timestamp Functions](https://trino.io/docs/current/functions/datetime.html)
- [Trino Iceberg Connector](https://trino.io/docs/current/connector/iceberg.html)
- [IANA Time Zone Database](https://www.iana.org/time-zones)

## Metadata

- **Created**: 2024-02-11
- **Timezone**: Asia/Ho_Chi_Minh (UTC+7)
- **Trino Version**: Compatible with Trino 400+
- **Iceberg Format Version**: V2

## License

This demo is for educational purposes.
