#!/bin/sh
# Start bench-nest with the SPEC caps. WORKERS env optional (default 2).
docker rm -f bench-nest >/dev/null 2>&1 || true
docker run -d --name bench-nest --network bench-net --cpuset-cpus 4-7 --cpus 4 --memory 8g --memory-swap 8g --ulimit nofile=65536:65536 \
  -e NODE_ENV=production -e PORT=8080 -e POOL_SIZE=20 -e WORKERS="${WORKERS:-4}" -e JWT_SECRET=bench-secret \
  -e DATABASE_URL=postgres://bench:bench@bench-pg:5432/bench_nest \
  bench-nest:latest
