#!/usr/bin/env bash
set -euo pipefail

k=(kubectl --context lab4 -n lab4)

db_sql() {
    "${k[@]}" exec db-0 -- sh -ec 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 "$@"' sh "$@"
}

message="Kubernetes PVC works"

db_sql -c "CREATE TABLE IF NOT EXISTS persistence_test (message TEXT PRIMARY KEY); INSERT INTO persistence_test VALUES ('$message') ON CONFLICT DO NOTHING;"
db_sql -c 'SELECT * FROM persistence_test;'

old_uid=$("${k[@]}" get pod db-0 -o jsonpath='{.metadata.uid}')
printf 'Old Pod UID: %s\n' "$old_uid"

"${k[@]}" delete pod db-0 --wait=true --timeout=180s
"${k[@]}" wait --for=create pod/db-0 --timeout=180s
"${k[@]}" wait --for=condition=Ready pod/db-0 --timeout=180s

new_uid=$("${k[@]}" get pod db-0 -o jsonpath='{.metadata.uid}')
printf 'New Pod UID: %s\n' "$new_uid"
[[ "$old_uid" != "$new_uid" ]]

result=$(db_sql -Atc "SELECT message FROM persistence_test WHERE message = '$message';")
[[ "$result" == "$message" ]]
db_sql -c 'SELECT * FROM persistence_test;'
"${k[@]}" get pvc
printf 'Persistence check: OK\n'
