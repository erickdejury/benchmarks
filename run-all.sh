#!/bin/bash
# Full run: Postgres + data, build all four apps, HTTP step load, then WebSocket fan-out.
# Needs Docker and at least 8 cores (load gen on 0-1, Postgres on 2-3, app on 4-7).
set -eu
cd "$(dirname "$0")"
FWS=${FWS:-"phoenix nest laravel-rust go"}
docker run --rm -v "$PWD":/b node:22-alpine node /b/k6/gen-tokens.mjs
docker inspect bench-pg >/dev/null 2>&1 || ./db/up.sh
for fw in $FWS; do ./$fw/build.sh; done
for fw in $FWS; do ./run-bench2.sh "$fw"; done
for fw in $FWS; do
  for o in $FWS; do docker rm -f bench-$o >/dev/null 2>&1; done
  ./db/kill-conns.sh >/dev/null
  ./run-ws.sh "$fw" 1000 2000 5000
  docker rm -f bench-$fw >/dev/null 2>&1
done
echo "done: results/<fw>/*.jsonl"
