# Trino Iceberg - Xử lý Timestamp UTC & Timezone Asia/Ho_Chi_Minh

Giả lập luồng dữ liệu: **Lưu UTC** trong lakehouse Trino Iceberg, **xử lý** theo timezone Asia/Ho_Chi_Minh.

## Cấu trúc

| File | Mô tả |
|------|-------|
| `01_ddl_create_tables.sql` | DDL tạo bảng nguồn `events_raw` và bảng đích `events_processed` |
| `02_insert_fake_data.sql` | Chèn dữ liệu mẫu (timestamp UTC) |
| `03_etl_transfer_data.sql` | Script ETL chuyển dữ liệu từ nguồn → đích, thêm cột HCM |
| `04_query_examples.sql` | Ví dụ truy vấn theo timezone HCM |

## Chạy script (Trino CLI)

```bash
# 1. Tạo bảng
trino -f 01_ddl_create_tables.sql

# 2. Chèn fake data
trino -f 02_insert_fake_data.sql

# 3. Chạy ETL
trino -f 03_etl_transfer_data.sql

# 4. (Tùy chọn) Chạy ví dụ query
trino -f 04_query_examples.sql
```

## Lưu ý cấu hình

- **Catalog**: Mặc định dùng `iceberg.default`. Đổi nếu catalog/schema khác.
- **Asia/Ho_Chi_Minh**: Timezone Việt Nam (UTC+7).

## Quy ước timezone

- `created_at_utc`, `updated_at_utc`: Luôn UTC (TIMESTAMP WITH TIME ZONE).
- `created_at_hcm`, `updated_at_hcm`: Thời gian local HCM (TIMESTAMP).
- `partition_date`: Ngày theo UTC.
- `partition_date_hcm`: Ngày theo HCM (dùng khi filter theo "ngày ở VN").

## Ví dụ cross-day

- `2025-02-11 17:00:00 UTC` = `2025-02-12 00:00:00 HCM`
- Event này có `partition_date = 2025-02-11` nhưng `partition_date_hcm = 2025-02-12`.
