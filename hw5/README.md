Домашнее задание №5 

## Архитектура

| Сервис | Назначение |
|---|---|
| Apache Airflow 3.2.1 | Управление последовательностью выполнения задач |
| Apache Hadoop HDFS | Хранение исходных данных и результатов обработки |
| Apache Spark 3.5.8 | Обработка и агрегация данных |
| Apache Hadoop YARN | Управление ресурсами и запуск Spark-приложений |
| Apache Hive | Хранение метаданных и выполнение SQL-запросов |
| `team-19-en` | Узел запуска Airflow и Spark Driver |
## Структура проекта

Основные файлы, используемые при запуске и проверке:

```text
hw5/
├── README.md
├── airflow-env.sh
├── deploy.sh
├── run.sh
├── task.sh
├── expected.tsv
└── results/
    └── airflow.log
```

### Скрипты

| Файл | Назначение |
|---|---|
| `airflow-env.sh` | Настройка окружения Airflow |
| `deploy.sh` | Установка Airflow и инициализация базы метаданных |
| `run.sh` | Запуск DAG через `airflow dags test`, сохранение лога |
| `task.sh` | Проверка входных данных HDFS и итоговой таблицы Hive |
| `expected.tsv` | Ожидаемый результат для проверки таблицы |
| `results/airflow.log` | Лог выполнения DAG |

## Требования

- Работающие HDFS и YARN из ДЗ №1–2;
- работающий Hive из ДЗ №3;
- Spark 3.5.8 из ДЗ №4;
- Python 3.12;
- пользователь `team` на `team-19-en`;
- доступ к исходному CSV в HDFS.

## Развёртывание

### 1. Подключение

```bash
ssh team@178.236.27.75
```

### 2. Обновление репозитория

```bash
cd ~/data_platform_team_19
git pull --ff-only origin main
cd hw5
```

### 3. Проверка исходных данных

```bash
bash task.sh check_hdfs
```

Исходный файл должен находиться по адресу:

```text
hdfs://team-19-nn:9000/user/team/hw4/input/data.csv
```

### 4. Установка и запуск

```bash
bash deploy.sh
bash run.sh
```

`deploy.sh` устанавливает Airflow 3.2.1 в `~/airflow-hw5/venv` и инициализирует базу метаданных. 

`run.sh` выполняет задачи DAG через `airflow dags test` и сохраняет вывод в `results/airflow.log`.

## Обработка данных

DAG `hw5_hdfs_sales` выполняет четыре задачи последовательно:

1. `check_hdfs` — проверяет наличие и непустоту CSV в HDFS.
2. `spark_transform` — запускает `spark-submit --master yarn --deploy-mode client`. Driver работает на `team-19-en`, executor — в контейнере YARN. Spark использует `transform()` из [ДЗ №4](../hw4) для очистки названий товаров, приведения типов и фильтрации строк, затем рассчитывает активные дни, количество заказов, количество товаров и выручку по каждому товару.
3. `publish_table` — через Beeline создаёт внешнюю таблицу Hive, ссылающуюся на готовый снимок Parquet.
4. `verify_table` — читает данные через Hive и сравнивает результат с `expected.tsv`.

Для каждого прогона создаётся отдельный снимок в HDFS под `/user/team/hw5/product_sales`. Публикация выполняется после проверки статуса YARN и наличия файла `_SUCCESS`.

## Проверка

Из папки `hw5`:

```bash
bash task.sh verify_table
```

Проверить лог выполнения Airflow и статус Spark-приложения:

```bash
grep -E 'DagRun Finished:|Application-Id|Application-Type|State[[:space:]]*:' results/airflow.log
```

## Результаты

DAG завершился со статусом `success`.

Spark-приложение `application_1791570419008_0015` завершилось с типом `SPARK`, состоянием `FINISHED` и итоговым статусом `SUCCEEDED`. В HDFS проверены файл Parquet и маркер `_SUCCESS`.

Результат запроса к `hw5.product_sales`:

| product | active_days | orders | quantity | revenue |
|---|---:|---:|---:|---:|
| BOOK | 2 | 3 | 5 | 490.00 |
| PEN | 2 | 2 | 5 | 60.00 |

## Участники

| Участник | Telegram | GitHub |
|---|---|---|
| Николай Епифанов | `@lklklklklk26` | https://github.com/nikepf |
| Сергей Зайцев | `@cep3au` | https://github.com/serzai |
| Павел Ефимов | `@pafimov` | https://github.com/pafimov |
| Эмилия Шмыгина | `@Emi_shhh` | https://github.com/EmiliaShh |
