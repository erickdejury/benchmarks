#!/bin/bash
# Rebuild bench-laravel-rust:latest: release compile in a capped container, then a slim runtime image.
set -eo pipefail
cd "$(dirname "$0")"
DIR="$(pwd)"
LOCK=""
mkdir -p .cargo-home
START=$(date +%s)

$LOCK docker run --rm --name bench-lr-build --cpus 2 --memory 3g --memory-swap 3g \
  -e CARGO_BUILD_JOBS=2 -e CARGO_HOME=/cargo -e CARGO_TARGET_DIR=/src/target \
  --user "$(id -u):$(id -g)" -v "$DIR/.cargo-home":/cargo -v "$DIR":/src -w /src \
  rust:1-slim-bookworm cargo build --release 2>&1 | tail -40

$LOCK docker build -q -t bench-laravel-rust:latest -f Dockerfile .
echo "build took $(( $(date +%s) - START ))s"
docker image ls bench-laravel-rust:latest --format '{{.Repository}}:{{.Tag}} {{.Size}}'
