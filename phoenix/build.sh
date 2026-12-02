#!/bin/sh
# Rebuild bench-phoenix:latest. Compile + release in a capped elixir container, then a slim runtime image.
set -e
cd "$(dirname "$0")"
D=$(pwd)
start=$(date +%s)
docker run --rm --name bench-phx-build --cpus 2 --memory 3g --memory-swap 3g \
    --user "$(id -u):$(id -g)" -e HOME=/app/.home -e MIX_HOME=/app/.home/mix -e HEX_HOME=/app/.home/hex \
    -e MIX_ENV=prod -v "$D":/app -w /app elixir:1.18 \
    sh -c 'mix local.hex --force --if-missing && mix local.rebar --force --if-missing && mix deps.get --only prod && mix release --overwrite'
docker build -q -t bench-phoenix:latest .
echo "build took $(( $(date +%s) - start ))s"
