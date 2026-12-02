#!/bin/sh
# One-time: network + bench-pg + seeded bench_template
set -e
docker network inspect bench-net >/dev/null 2>&1 || docker network create bench-net
docker run -d --name bench-pg --network bench-net --cpuset-cpus 2,3 --cpus 2 --memory 3g --memory-swap 3g \
  -e POSTGRES_USER=bench -e POSTGRES_PASSWORD=bench -e POSTGRES_DB=postgres \
  postgres:17-alpine -c max_connections=200 -c shared_buffers=768MB -c effective_cache_size=2GB -c work_mem=8MB -c synchronous_commit=on
until docker exec bench-pg pg_isready -U bench >/dev/null 2>&1; do sleep 1; done
sleep 2
docker exec bench-pg psql -U bench -d postgres -qc "CREATE DATABASE bench_template"
docker exec -i bench-pg psql -U bench -d bench_template -q -v ON_ERROR_STOP=1 < "$(dirname "$0")/schema.sql"
for fw in laravel-rust phoenix nest go; do sh "$(dirname "$0")/reset.sh" $fw; done
