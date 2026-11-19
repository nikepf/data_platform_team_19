#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
. ./airflow-env.sh

test -x "$HOME/spark-hw4/bin/spark-submit"
test -x "$HOME/hadoop-hw1/bin/hdfs"
test -x "$HOME/hive-hw3/bin/beeline"
test -f "$HW4_DIR/pipeline.py"

if ! dpkg -s python3-venv 2>/dev/null | grep -q '^Status: install ok installed$'; then
  sudo apt-get update
  sudo apt-get install -y python3-venv
fi

version=3.2.1
python_version="$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
python3 -m venv "$AIRFLOW_HOME/venv"
python -m pip install --no-cache-dir "apache-airflow==$version" apache-airflow-providers-standard \
  --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-$version/constraints-$python_version.txt"
python -m pip check
airflow db migrate
