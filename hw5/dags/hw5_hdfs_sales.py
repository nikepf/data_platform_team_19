from pathlib import Path
from shlex import quote

import pendulum
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

TASK_SCRIPT = quote(str(Path(__file__).resolve().parents[1] / "task.sh"))

with DAG(
    dag_id="hw5_hdfs_sales",
    description="Сводка продаж из HDFS в Hive через Spark on YARN",
    start_date=pendulum.datetime(2026, 11, 19, tz="Europe/Moscow"),
    schedule=None,
    catchup=False,
    max_active_runs=1,
) as dag:
    check_hdfs = BashOperator(
        task_id="check_hdfs",
        bash_command=f"bash {TASK_SCRIPT} check_hdfs",
        do_xcom_push=False,
    )
    spark_transform = BashOperator(
        task_id="spark_transform",
        bash_command=f"bash {TASK_SCRIPT} spark_transform",
        env={"HW5_RUN_ID": "{{ run_id }}"},
        append_env=True,
        do_xcom_push=False,
    )
    publish_table = BashOperator(
        task_id="publish_table",
        bash_command=f"bash {TASK_SCRIPT} publish_table",
        env={"HW5_RUN_ID": "{{ run_id }}"},
        append_env=True,
        do_xcom_push=False,
    )
    verify_table = BashOperator(
        task_id="verify_table",
        bash_command=f"bash {TASK_SCRIPT} verify_table",
        do_xcom_push=False,
    )

    check_hdfs >> spark_transform >> publish_table >> verify_table
