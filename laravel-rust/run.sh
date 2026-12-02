#!/bin/sh
# Start bench-laravel-rust with the SPEC caps (HTTP on 8080, Reverb WebSockets on 8081).
set -e
docker rm -f bench-laravel-rust >/dev/null 2>&1 || true
docker run -d --name bench-laravel-rust --network bench-net --cpuset-cpus 4-7 --cpus 4 --memory 8g --memory-swap 8g --ulimit nofile=65536:65536 \
  -e DATABASE_URL=postgres://bench:bench@bench-pg:5432/bench_laravel_rust \
  -e JWT_SECRET=bench-secret -e POOL_SIZE=20 -e PORT=8080 \
  -e APP_URL=http://bench-laravel-rust:8080 -e APP_KEY=base64:YmVuY2gtbGFyYXZlbC1ydXN0LWtleS0zMmJ5dGVzISE= \
  bench-laravel-rust:latest
