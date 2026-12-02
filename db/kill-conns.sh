#!/bin/sh
# Terminate every client connection on bench-pg (except this one), then print how many remain.
docker exec bench-pg psql -U bench -d postgres -qAt -c "SELECT count(pg_terminate_backend(pid)) FROM pg_stat_activity WHERE pid <> pg_backend_pid() AND backend_type = 'client backend'" >/dev/null
sleep 1
docker exec bench-pg psql -U bench -d postgres -qAt -c "SELECT count(*) FROM pg_stat_activity WHERE pid <> pg_backend_pid() AND backend_type = 'client backend'"
