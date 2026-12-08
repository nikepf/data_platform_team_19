#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")"
source /usr/cloudberry-db/cloudberry-env.sh
set -u

mkdir -p results
csv_file="$(mktemp --suffix=.csv /srv/gpfdist/team19/team19_taxi.XXXXXXXX)"
trap 'rm -f -- "$csv_file"' EXIT

cp -- /srv/gpfdist/taxi_small.csv "$csv_file"
chmod 0644 "$csv_file"

csv_rows="$(awk 'END { print NR - 1 }' "$csv_file")"
csv_bytes="$(stat -c '%s' "$csv_file")"
csv_uri="gpfdist://team-05-en:8081/team19/${csv_file##*/}"

printf 'CSV: %s строк, %s байт\n' "$csv_rows" "$csv_bytes" | tee results/run.log

psql -X -w -h team-05-nn -U team19 -d idp \
  -P pager=off -v ON_ERROR_STOP=1 \
  -v "csv_uri=$csv_uri" -v "csv_rows=$csv_rows" \
  --single-transaction -f load.sql 2>&1 | tee -a results/run.log

rm -- "$csv_file"
trap - EXIT
printf 'CSV удалён\n' | tee -a results/run.log
