#!/bin/bash
# Chạy toàn bộ script Trino theo thứ tự
# Usage: ./run_all.sh [trino-command]
# Default: trino (hoặc trino --server localhost:8080)

TRINO_CMD="${1:-trino}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== 1. DDL - Tạo bảng ==="
"$TRINO_CMD" -f "$SCRIPT_DIR/01_ddl_create_tables.sql" || exit 1

echo "=== 2. Insert fake data ==="
"$TRINO_CMD" -f "$SCRIPT_DIR/02_insert_fake_data.sql" || exit 1

echo "=== 3. ETL - Transfer data ==="
"$TRINO_CMD" -f "$SCRIPT_DIR/03_etl_transfer_data.sql" || exit 1

echo "=== 4. Query examples ==="
"$TRINO_CMD" -f "$SCRIPT_DIR/04_query_examples.sql" || exit 1

echo "=== Hoàn thành ==="
