#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
. ./airflow-env.sh
. "$HW4_DIR/env.sh"

hdfs_uri=hdfs://team-19-nn:9000
input="$hdfs_uri/user/team/hw4/input/data.csv"
snapshots="$hdfs_uri/user/team/hw5/product_sales"
task="${1:?Укажите задачу}"

if [[ "$task" == spark_transform || "$task" == publish_table ]]; then
  run_key="$(printf '%s' "${HW5_RUN_ID:?Нет Airflow run_id}" | sha256sum | cut -d ' ' -f 1)"
  snapshot="$snapshots/$run_key"
fi

case "$task" in
  check_hdfs)
    if ! hdfs dfs -test -s "$input"; then
      printf 'Нет данных: %s\n' "$input" >&2
      exit 1
    fi
    hdfs dfs -ls "$input"
    ;;
  spark_transform)
    if hdfs dfs -test -e "$snapshot/_SUCCESS"; then
      printf 'Готовый снимок %s\n' "$snapshot"
      exit 0
    fi
    work_dir="$(mktemp -d)"
    trap 'rm -rf "$work_dir"' EXIT
    spark-submit --master yarn --deploy-mode client --num-executors 1 \
      --py-files "$HW4_DIR/pipeline.py" product_sales.py "$input" "$snapshot.staging" \
      2>&1 | tee "$work_dir/spark.log"

    app_id="$(sed -nE 's/.*Submitted application (application_[0-9]+_[0-9]+).*/\1/p' "$work_dir/spark.log" | tail -n 1)"
    if [ -z "$app_id" ]; then
      printf 'Нет YARN application ID\n' >&2
      exit 1
    fi
    yarn application -status "$app_id" | tee "$work_dir/yarn.txt"
    grep -Eq '^[[:space:]]*Application-Type[[:space:]]*:[[:space:]]*SPARK[[:space:]]*$' "$work_dir/yarn.txt"
    grep -Eq '^[[:space:]]*State[[:space:]]*:[[:space:]]*FINISHED[[:space:]]*$' "$work_dir/yarn.txt"
    grep -Eq '^[[:space:]]*Final-State[[:space:]]*:[[:space:]]*SUCCEEDED[[:space:]]*$' "$work_dir/yarn.txt"
    hdfs dfs -test -e "$snapshot.staging/_SUCCESS"
    hdfs dfs -mv "$snapshot.staging" "$snapshot"
    printf 'Parquet: %s\n' "$snapshot"
    ;;
  publish_table)
    hdfs dfs -test -e "$snapshot/_SUCCESS"
    beeline_hw4 -e "
CREATE DATABASE IF NOT EXISTS hw5;
CREATE EXTERNAL TABLE IF NOT EXISTS hw5.product_sales (
  product STRING,
  active_days BIGINT,
  orders BIGINT,
  quantity BIGINT,
  revenue DECIMAL(12,2)
)
STORED AS PARQUET
LOCATION '$snapshot';
ALTER TABLE hw5.product_sales SET LOCATION '$snapshot';
"
    ;;
  verify_table)
    actual="$(beeline_hw4 -e '
SELECT product, active_days, orders, quantity, revenue
FROM hw5.product_sales
ORDER BY product;
')"
    printf '%s\n' "$actual" | diff -u expected.tsv -
    printf '%s\n' "$actual"
    ;;
  *)
    printf 'Неизвестная задача: %s\n' "$task" >&2
    exit 2
    ;;
esac
