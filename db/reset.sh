#!/bin/sh
# Usage: db/reset.sh <fw>   — recreate bench_<fw> from bench_template (stop bench-<fw> first)
set -e
fw="$1"; db="bench_$(echo "$fw" | tr - _)"
docker exec bench-pg psql -U bench -d postgres -qc "DROP DATABASE IF EXISTS $db WITH (FORCE)"
docker exec bench-pg psql -U bench -d postgres -qc "CREATE DATABASE $db TEMPLATE bench_template"
echo "reset $db"
