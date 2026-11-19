import argparse

from pyspark.sql import SparkSession, functions as F

from pipeline import transform


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("input")
    parser.add_argument("output")
    args = parser.parse_args()

    spark = SparkSession.builder.appName("hw5-airflow-product-sales").getOrCreate()
    try:
        if spark.sparkContext.master != "yarn":
            raise RuntimeError("Требуется Spark on YARN")
        source = (
            spark.read.option("header", True)
            .option("mode", "FAILFAST")
            .schema("id STRING, product STRING, quantity STRING, price STRING, dt STRING")
            .csv(args.input)
        )
        summary = transform(source).groupBy("product").agg(
            F.countDistinct("dt").alias("active_days"),
            F.sum("orders").alias("orders"),
            F.sum("quantity").alias("quantity"),
            F.sum("revenue").cast("decimal(12,2)").alias("revenue"),
        )
        summary.write.mode("overwrite").parquet(args.output)
    finally:
        spark.stop()


if __name__ == "__main__":
    main()
