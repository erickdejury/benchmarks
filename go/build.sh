#!/bin/bash
# Rebuild bench-go:latest: static Go build in a capped container, then a distroless runtime image.
set -eo pipefail
cd "$(dirname "$0")"
DIR="$(pwd)"
LOCK=""
GO_IMAGE=golang:1-bookworm
mkdir -p .gocache .gomod bin
START=$(date +%s)

$LOCK docker run --rm --name bench-go-build --cpus 2 --memory 3g --memory-swap 3g \
  --user "$(id -u):$(id -g)" -e HOME=/src -e GOCACHE=/src/.gocache -e GOMODCACHE=/src/.gomod \
  -e CGO_ENABLED=0 -e GOFLAGS=-trimpath -v "$DIR":/src -w /src \
  $GO_IMAGE sh -c 'go mod tidy && go build -ldflags="-s -w" -o bin/bench-go . && go version' 2>&1 | tail -40

$LOCK docker build -q -t bench-go:latest -f Dockerfile .
echo "build took $(( $(date +%s) - START ))s"
docker image ls bench-go:latest --format '{{.Repository}}:{{.Tag}} {{.Size}}'
