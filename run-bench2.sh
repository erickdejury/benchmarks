#!/bin/bash
# Usage: ./run-bench2.sh <fw> [scenarios...]   wrk2, big caps. One framework at a time.
set -u
B=$(cd "$(dirname "$0")" && pwd); fw=$1; shift; SCNS=${*:-"health part list order me queries"}
C=bench-$fw; OUT=${OUT:-$B/results/$fw}; mkdir -p $OUT; R=${OUT#$B}
RATES=${RATES:-"500 1000 2000 4000 8000 16000 32000 64000 128000 192000 256000"}
WRK="docker run --rm --name bench-wrk --network bench-net --cpuset-cpus 0,1 --cpus 2 --memory 2g --memory-swap 2g -v $B:/b cylab/wrk2"
start_app() {
  docker rm -f $C >/dev/null 2>&1
  t0=$(date +%s%N); (cd $B/$fw && ./run.sh >/dev/null)
  ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $C)
  until curl -sf -o /dev/null -H "Host: $C:8080" http://$ip:8080/health; do sleep 0.05; done
  echo $(( ($(date +%s%N) - t0) / 1000000 ))
}
for o in phoenix nest laravel-rust go; do docker rm -f bench-$o >/dev/null 2>&1; done
docker restart bench-pg >/dev/null; until docker exec bench-pg pg_isready -U bench >/dev/null 2>&1; do sleep 1; done; sleep 2
$B/db/reset.sh $fw >/dev/null; echo "$fw pg restarted, conns left: $($B/db/kill-conns.sh)"
cold=$(start_app); echo "{\"cold_start_ms\":$cold,\"image\":$(docker image inspect bench-$fw:latest -f '{{.Size}}')}" > $OUT/meta.json
echo "$fw cold start ${cold}ms"
for s in $SCNS; do
  docker run --rm --name bench-wrk --network bench-net --cpuset-cpus 0,1 -e SCN=$s -v $B:/b cylab/wrk2 -t2 -c128 -d10s -R1000 -s /b/wrk/bench.lua http://$C:8080 >/dev/null 2>&1   # warmup
  : > $OUT/$s.jsonl
  for r in $RATES; do
    ( while true; do docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' $C bench-pg; sleep 2; done ) > $OUT/.stats 2>/dev/null & sp=$!
    rm -f $OUT/.wrk
    docker run --rm --name bench-wrk --network bench-net --cpuset-cpus 0,1 --cpus 2 --memory 2g --memory-swap 2g -e SCN=$s -v $B:/b cylab/wrk2 \
      -t2 -c256 -d25s -R$r --latency -s /b/wrk/bench.lua http://$C:8080 > $OUT/.wrk 2>&1
    kill $sp 2>/dev/null; wait $sp 2>/dev/null
    cp $OUT/.wrk $OUT/$s-$r.wrk
    line=$(docker run --rm -v $B:/b node:22-alpine node /b/step2.mjs /b$R/.wrk $r /b$R/.stats); rc=$?
    echo "$line" >> $OUT/$s.jsonl; echo "$fw $s $line"
    [ $rc -ne 0 ] && break
    sleep 3
  done
  docker rm -f $C >/dev/null 2>&1; echo "$fw $s done, conns left after kill: $($B/db/kill-conns.sh)"
  [ "$s" != "${SCNS##* }" ] && start_app >/dev/null
done
