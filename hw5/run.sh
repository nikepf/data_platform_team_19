#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
. ./airflow-env.sh

mkdir -p results
flock -n "$AIRFLOW_HOME/run.lock" airflow dags test hw5_hdfs_sales "$@" 2>&1 | tee results/airflow.log
