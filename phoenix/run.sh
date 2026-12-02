#!/bin/sh
docker rm -f bench-phoenix >/dev/null 2>&1 || true
docker run -d --name bench-phoenix --network bench-net --cpuset-cpus 4-7 --cpus 4 --memory 8g --memory-swap 8g --ulimit nofile=65536:65536 \
  -e DATABASE_URL=postgres://bench:bench@bench-pg:5432/bench_phoenix \
  -e JWT_SECRET=bench-secret -e POOL_SIZE=20 -e PORT=8080 \
  bench-phoenix:latest
