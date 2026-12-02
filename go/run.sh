#!/bin/sh
# Start bench-go with the current bench caps (HTTP + WebSocket /ws on 8080).
set -e
docker rm -f bench-go >/dev/null 2>&1 || true
docker run -d --name bench-go --network bench-net --cpuset-cpus 4-7 --cpus 4 --memory 8g --memory-swap 8g --ulimit nofile=65536:65536 \
  -e DATABASE_URL=postgres://bench:bench@bench-pg:5432/bench_go \
  -e JWT_SECRET=bench-secret -e POOL_SIZE=20 -e PORT=8080 \
  bench-go:latest
