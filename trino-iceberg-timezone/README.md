# Trino Iceberg - UTC Timestamp & Asia/Ho_Chi_Minh Timezone Processing

## Bối cảnh / Context

Trong kiến trúc Lakehouse sử dụng Trino + Iceberg, tất cả các cột timestamp
**bắt buộc phải lưu theo chuẩn UTC** (Iceberg specification). Tuy nhiên, khi xử
lý dữ liệu cho business tại Việt Nam, cần chuyển đổi sang timezone
`Asia/Ho_Chi_Minh` (UTC+7).

### Quy tắc quan trọng

| Quy tắc | Mô tả |
|---------|-------|
| **Storage Layer** | Luôn lưu `TIMESTAMP(6)` (without timezone) dưới dạng UTC |
| **Processing Layer** | Dùng `AT TIME ZONE` để chuyển đổi khi cần xử lý |
| **Presentation Layer** | Hiển thị theo `Asia/Ho_Chi_Minh` cho business users |

## Cấu trúc file

```
trino-iceberg-timezone/
├── README.md                          # Tài liệu hướng dẫn
├── 01_ddl_source_tables.sql           # DDL tạo bảng nguồn (Bronze/Raw layer)
├── 02_ddl_target_tables.sql           # DDL tạo bảng đích (Silver/Processed layer)
├── 03_fake_data.sql                   # Insert dữ liệu giả lập
├── 04_etl_source_to_target.sql        # ETL script chuyển đổi dữ liệu
└── 05_validation_queries.sql          # Các query kiểm tra kết quả
```

## Kịch bản giả lập

- **Domain**: Hệ thống đơn hàng thương mại điện tử (E-commerce Orders)
- **Source**: Bảng raw orders từ nhiều nguồn (API, CDC, file import) - lưu UTC
- **Target**: Bảng đã xử lý, enriched với các cột thời gian theo Vietnam timezone
  để phục vụ báo cáo kinh doanh

## Cách chạy

Chạy lần lượt các file SQL trên Trino theo thứ tự:

```bash
trino --catalog iceberg --schema lakehouse < 01_ddl_source_tables.sql
trino --catalog iceberg --schema lakehouse < 02_ddl_target_tables.sql
trino --catalog iceberg --schema lakehouse < 03_fake_data.sql
trino --catalog iceberg --schema lakehouse < 04_etl_source_to_target.sql
trino --catalog iceberg --schema lakehouse < 05_validation_queries.sql
```

## Lưu ý kỹ thuật

1. **Iceberg chỉ hỗ trợ `TIMESTAMP(6)` without timezone**: Nên mọi giá trị
   timestamp đều phải là UTC trước khi ghi vào Iceberg.
2. **`AT TIME ZONE`**: Trino function dùng để chuyển đổi timezone.
   - `TIMESTAMP '2025-01-15 03:00:00' AT TIME ZONE 'Asia/Ho_Chi_Minh'`
     → `2025-01-15 10:00:00 Asia/Ho_Chi_Minh`
3. **Partitioning theo ngày Vietnam**: Khi partition theo ngày business (Vietnam),
   cần tính `DATE` từ timestamp đã chuyển timezone trước khi dùng làm partition key.
4. **Session timezone**: Có thể set `SET SESSION timezone = 'Asia/Ho_Chi_Minh'`
   nhưng **không nên** vì sẽ ảnh hưởng toàn bộ session và dễ gây nhầm lẫn.
