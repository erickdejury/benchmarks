#!/bin/bash
# Usage: ./run-ws.sh <fw> [N...]
set -u
B=$(cd "$(dirname "$0")" && pwd); fw=$1; shift; NS=${*:-"1000 2000 5000"}; C=bench-$fw; OUT=$B/results/$fw; mkdir -p $OUT
docker rm -f $C >/dev/null 2>&1; (cd $B/$fw && WORKERS=1 ./run.sh >/dev/null); sleep 5
: > $OUT/ws.jsonl
for n in $NS; do
  docker run --rm --name bench-k6 --user $(id -u):$(id -g) --network bench-net --cpuset-cpus 0,1 --cpus 2 --memory 8g --memory-swap 8g \
    -v $B:/b -v $B/$fw/k6-ws-adapter.js:/k6/adapter.js:ro grafana/k6:latest run -q --summary-export /b/results/$fw/.ws.json \
    -e HOST=$C:8080 -e N=$n /b/k6/ws.js > $OUT/ws-k6-$n.log 2>&1
  docker run --rm -v $B:/b node:22-alpine node -e '
    const m=JSON.parse(require("fs").readFileSync("/b/results/'$fw'/.ws.json")).metrics, n='$n';
    const f=m.fanout_ms||{}; console.log(JSON.stringify({clients:n, opened:m.ws_opened?.count||0, delivered_pct:+(100*(m.pings_received?.count||0)/(n*20)).toFixed(2),
      p50:+(f.med||0).toFixed(1), p95:+(f["p(95)"]||0).toFixed(1), p99:+(f["p(99)"]||0).toFixed(1), max:+(f.max||0).toFixed(1)}))' | tee -a $OUT/ws.jsonl
  sleep 10
done
docker rm -f $C >/dev/null 2>&1
