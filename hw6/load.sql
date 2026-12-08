SELECT current_user, current_database();

DROP EXTERNAL TABLE IF EXISTS team19.team19_ext;
DROP TABLE IF EXISTS team19.team19_daily, team19.team19_taxi;

CREATE EXTERNAL TABLE team19.team19_ext (
    pickup_day       date,
    pickup_zone_id   integer,
    passenger_count  numeric,
    trip_distance    numeric,
    amount_cents     bigint,
    vendor_id        integer,
    pickup_at        timestamp,
    dropoff_at       timestamp
)
LOCATION (:'csv_uri')
FORMAT 'CSV' (HEADER);

SELECT count(*) AS external_rows FROM team19.team19_ext
\gset

CREATE TABLE team19.team19_taxi AS
SELECT * FROM team19.team19_ext
DISTRIBUTED BY (pickup_at);

SELECT count(*) AS loaded_rows,
       count(*) FILTER (WHERE gp_segment_id = 0) AS seg0,
       count(*) FILTER (WHERE gp_segment_id = 1) AS seg1
FROM team19.team19_taxi
\gset

SELECT :csv_rows AS csv_rows, :external_rows AS external_rows, :loaded_rows AS loaded_rows;
SELECT *
FROM (VALUES (0, :seg0), (1, :seg1)) AS s(gp_segment_id, rows)
ORDER BY gp_segment_id;

SELECT round(
    greatest(:seg0, :seg1)::numeric / nullif(least(:seg0, :seg1), 0), 3
) AS max_min_ratio;

SELECT (
    :csv_rows = :external_rows
    AND :csv_rows = :loaded_rows
    AND :seg0 > 0
    AND :seg1 > 0
    AND :seg0 + :seg1 = :loaded_rows
    AND greatest(:seg0, :seg1) <= 2 * least(:seg0, :seg1)
) AS checks_ok
\gset

\if :checks_ok
\else
DO $$ BEGIN RAISE EXCEPTION 'Проверьте строки и сегменты'; END; $$;
\endif

\echo По поставщикам
SELECT vendor_id,
       count(*) AS trips,
       round(sum(amount_cents) / 100.0, 2) AS revenue_usd,
       round(avg(trip_distance), 2) AS avg_distance
FROM team19.team19_taxi
GROUP BY vendor_id
ORDER BY trips DESC, vendor_id;

\echo По районам посадки
SELECT coalesce(nullif(z.borough, ''), 'Unknown') AS borough,
       count(*) AS trips,
       round(sum(t.amount_cents) / 100.0, 2) AS revenue_usd,
       round(avg(t.trip_distance), 2) AS avg_distance
FROM team19.team19_taxi AS t
LEFT JOIN public.taxi_zones AS z ON z.location_id = t.pickup_zone_id
GROUP BY 1
ORDER BY trips DESC, borough;

CREATE TABLE team19.team19_daily AS
SELECT pickup_day,
       count(*) AS trips,
       round(sum(amount_cents) / 100.0, 2) AS revenue_usd,
       round(avg(trip_distance), 2) AS avg_distance
FROM team19.team19_taxi
GROUP BY pickup_day
DISTRIBUTED BY (pickup_day);

SELECT * FROM team19.team19_daily ORDER BY pickup_day;
SELECT count(*) AS days, sum(trips) AS daily_trips, sum(revenue_usd) AS daily_revenue_usd
FROM team19.team19_daily;

ANALYZE team19.team19_taxi;
ANALYZE team19.team19_daily;

SELECT sotdtablename AS table_name,
       sotdsize + coalesce(sotdtoastsize, 0) + coalesce(sotdadditionalsize, 0) AS bytes
FROM gp_toolkit.gp_size_of_table_disk
WHERE sotdschemaname = 'team19'
  AND sotdtablename IN ('team19_taxi', 'team19_daily')
ORDER BY table_name;

DROP EXTERNAL TABLE team19.team19_ext;
SELECT to_regclass('team19.team19_ext') IS NULL AS external_removed;
