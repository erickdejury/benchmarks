#!/bin/sh
# Rebuild bench-nest:latest. Compile + prod-prune inside a capped container, then a COPY-only image build.
set -e
cd "$(dirname "$0")"
DIR="$(pwd)"
start=$(date +%s)
docker run --rm --name bench-nest-build --cpus 2 --memory 3g --memory-swap 3g \
  --user "$(id -u):$(id -g)" -e HOME=/app/.home -e npm_config_cache=/app/.npm-cache \
  -e NODE_OPTIONS=--max-old-space-size=2048 -v "$DIR":/app -w /app node:22-alpine \
  sh -c 'rm -rf dist node_modules && npm install --no-audit --no-fund && npx tsc -p tsconfig.json && npm prune --omit=dev --no-audit --no-fund'
docker build -q -t bench-nest:latest .
echo "built bench-nest:latest in $(( $(date +%s) - start ))s"
