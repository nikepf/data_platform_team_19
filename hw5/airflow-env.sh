#!/usr/bin/env bash
HW5_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export AIRFLOW_HOME="$HOME/airflow-hw5"
export AIRFLOW__CORE__DAGS_FOLDER="$HW5_DIR/dags"
export AIRFLOW__CORE__LOAD_EXAMPLES=False
export AIRFLOW__CORE__PARALLELISM=1
export AIRFLOW__API__HOST=127.0.0.1
export AIRFLOW__API__PORT=8080
export AIRFLOW__API__WORKERS=1
export AIRFLOW__DAG_PROCESSOR__PARSING_PROCESSES=1
export AIRFLOW__LOGGING__COLORED_CONSOLE_LOG=False

if [ -z "${HW4_DIR:-}" ]; then
  HW4_DIR="$HW5_DIR/../hw4"
  if [ ! -f "$HW4_DIR/env.sh" ]; then
    HW4_DIR="$HOME/hw4-spark"
  fi
fi
HW4_DIR="$(cd "$HW4_DIR" && pwd)"
export HW4_DIR
export PATH="$AIRFLOW_HOME/venv/bin:$PATH"
