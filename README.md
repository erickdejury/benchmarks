# Laravel Rust vs Phoenix vs Go vs NestJS

The same small marketplace API built four times, given the same hardware and the same Postgres, then hit with rising traffic until each one broke.

- Write-up: https://erick.africa/articles/backend-framework-benchmark
- Built and run with Claude Opus 5.5: it wrote the four apps and the load harness, ran every step on the server and drafted the write-up.

## Results

Requests per second, **higher is better**. Each cell is **sustained · peak**:

- **sustained**: the most req/s delivered in a step with p99 ≤ 50 ms, no errors, and at least 90% of the target rate.
- **peak**: the most req/s delivered in any step, at any latency.

Bold marks the best sustained figure in each row.

| Scenario | Go | Laravel Rust | Phoenix | NestJS |
|---|---|---|---|---|
| Health check (no DB) | **189.5k · 246k req/s** | 61.3k · 169k req/s | 62.3k · 134k req/s | 15.6k · 28.2k req/s |
| Part by ID (1 indexed query) | 31.2k · 41.9k req/s | **31.6k · 44.3k req/s** | 15.8k · 37.5k req/s | 3.8k · 11.3k req/s |
| Paged list + join | none · 1.4k req/s | 498 · 1.8k req/s | **992 · 1.4k req/s** | 498 · 1.2k req/s |
| Create order (txn + row lock) | 3.9k · 6.5k req/s | 3.9k · 5.8k req/s | **4.0k · 6.3k req/s** | 2.0k · 3.1k req/s |
| My orders (JWT + scoped query) | 1.9k · 4.8k req/s | **7.9k · 8.7k req/s** | 7.8k · 12.3k req/s | 1.9k · 3.9k req/s |
| 20 queries per request | none · 2.4k req/s | **2.0k · 2.9k req/s** | **2.0k · 2.5k req/s** | 498 · 1.2k req/s |

"none" means p99 never went under 50 ms at any rate (Go: 76 ms at 1.9k req/s on 20 queries).

### Footprint (lower is better, best first)

| Peak memory under load | Cold start to first 200 | Image size | Clean build (2 cores) |
|---|---|---|---|
| Go 50 MB | Laravel Rust 247 ms | Go 43 MB | Phoenix 49 s |
| Laravel Rust 89 MB | Go 293 ms | Laravel Rust 183 MB | Go 62 s |
| Phoenix 280 MB | Phoenix 1,203 ms | Phoenix 234 MB | NestJS 115 s |
| NestJS 723 MB | NestJS 2,476 ms | NestJS 347 MB | Laravel Rust 509 s |

### Realtime (WebSocket fan-out)

One broadcast a second, 20 times, to every connected client. p99 delivery latency, **lower is better**:

| Clients | Go | Laravel Rust | Phoenix | NestJS |
|---|---|---|---|---|
| 1,000 | 46 ms | 56 ms | 94 ms | **39 ms** |
| 2,000 | **49 ms** | 50 ms | 194 ms | 115 ms |
| 5,000 | 240 ms | 297 ms | 210 ms | **116 ms** |

All four delivered 100% of messages at every size. At 5,000 clients the load generator was the limit, so read this as a tie.

### What ran out

- No app passed 1 GB of its 8 GB.
- On the health check and part by ID, each app stopped because its own 4 cores were full.
- On the other scenarios, Postgres's 2 cores filled first.
- When the database fell behind, Phoenix (Ecto) refused requests that waited too long for a connection: errors, but latency stayed sane. Go, Laravel Rust and NestJS queued them instead: no errors, but seconds of latency.

## What each app does

Defined in [SPEC.md](SPEC.md) and checked by [contract.mjs](contract.mjs) (18 checks, all four pass). Each app has to:

- `GET /health`
- `GET /parts/:id`: one indexed read
- `GET /parts?brand=&page=`: 20 parts of a brand with their store, in one query
- `POST /orders`: JWT, validation, then one transaction with `SELECT ... FOR UPDATE` on the part, a stock decrement and an insert
- `GET /me/orders`: JWT, then the last 20 orders with part names
- `GET /queries?n=20`: 20 separate reads
- `POST /broadcast` plus WebSocket subscribers on topic `bench`

Data: 100k parts, 200k orders, 1k users, 1k stores ([db/schema.sql](db/schema.sql)).

| App | Stack |
|---|---|
| [go/](go) | Go 1.27.4, Gin 1.12 on net/http, GORM 1.31 + pgx 5.10, golang-jwt v5, gorilla/websocket 1.5 |
| [laravel-rust/](laravel-rust) | laravel-rust 0.1.4 beta (Axum 0.8, sqlx 0.9), `#[model]`, Reverb, jsonwebtoken |
| [phoenix/](phoenix) | Elixir 1.18 / OTP 28, Phoenix 1.8 on Bandit, Ecto 3.15 + Postgrex, Joken, Channels |
| [nest/](nest) | Node 22, NestJS 11 on Express 5 (4 cluster workers), TypeORM 0.3 + pg, ws gateway |

Each folder's `NOTES.md` lists exact versions and anything the framework could not do idiomatically.

## Setup

| Part | Cores | Memory | Notes |
|---|---|---|---|
| Machine | 8 vCPU AMD EPYC 9645 | 16 GB | Debian 13, Docker 29 |
| App under test | cpus 4-7 | 8 GB | `POOL_SIZE=20`, `nofile=65536`, one app at a time |
| Postgres 17 | cpus 2-3 | 3 GB | `shared_buffers=768MB`, restarted per framework |
| Load generator | cpus 0-1 | 2 GB (wrk2), 8 GB (k6) | wrk2 for HTTP, k6 for WebSocket |

- **HTTP:** wrk2 at a fixed rate with 256 connections, in 25 s steps: 500, 1k, 2k, 4k, 8k, 16k, 32k, 64k, 128k, 192k, 256k req/s.
- **Stop rule:** a scenario stops at the first step where p99 > 500 ms, errors > 5%, or delivered < 90% of the target.
- **Fresh state:** Postgres connections are killed and the app is restarted between scenarios. The database is recreated from a template per framework.

## How to run

You need Docker and a machine with at least 8 cores and 16 GB. The run scripts pin containers to cores 0-7, so run on a quiet machine: anything else running skews the numbers.

```bash
git clone https://github.com/erickdejury/benchmarks && cd benchmarks

# everything: Postgres + seed, build all four images, HTTP steps, WebSocket runs
./run-all.sh                      # roughly 3-4 hours

# or step by step
docker run --rm -v "$PWD":/b node:22-alpine node /b/k6/gen-tokens.mjs   # JWTs for the auth scenarios
./db/up.sh                        # network bench-net, bench-pg, seeded template, one DB per app
./go/build.sh                     # builds inside capped containers, no local toolchain needed
./go/run.sh                       # starts bench-go on bench-net:8080
docker run --rm --network bench-net -v "$PWD":/b node:22-alpine node /b/contract.mjs http://bench-go:8080   # ALL PASS
./run-bench2.sh go                # all six HTTP scenarios
./run-bench2.sh go health part    # or just some
RATES="500 1000 2000" ./run-bench2.sh go list   # custom rate steps
./run-ws.sh go 1000 2000 5000     # WebSocket fan-out
```

Replace `go` with `phoenix`, `nest` or `laravel-rust`. Run only some frameworks with `FWS="go phoenix" ./run-all.sh`.

### Output

- `results/<fw>/<scenario>.jsonl`: one line per step, `{rate, rps, p50, p95, p99, max, err, appCpu, pgCpu, appMemMiB}`.
  - Latencies are in ms, `err` is % of requests, and the CPU figures are % of one core (app max 400, Postgres max 200).
- `results/<fw>/<scenario>-<rate>.wrk`: the raw wrk2 output for each step.
- `results/<fw>/meta.json`: cold start in ms and image size.
- `results/<fw>/ws.jsonl`: `{clients, opened, delivered_pct, p50, p95, p99, max}` per client count.

`results/phoenix-hi/` holds Phoenix's health-check steps above 128k req/s, run separately and merged into the tables above.

## Caveats

- **One run per step on one machine.** Treat gaps under about 20% as a tie.
- **`/queries` concurrency differs.** NestJS fires its 20 queries concurrently (`Promise.all`); Phoenix, Laravel Rust and Go run them one after another.
- **The paged list is limited by Postgres.** Postgres picks a primary-key scan for `brand = ? ORDER BY id DESC OFFSET`, which caps all four at about the same rate. Keyset pagination would fix it; it was kept as specified.
- **NestJS realtime ran with one worker.** Its WebSocket runs used `WORKERS=1`, because the gateway has no cross-worker fan-out without Redis.
- **Laravel Rust's Reverb is a second process.** It runs from the same binary on port 8081 and shares the app's caps.
- **Go's weak spots may be GORM.** The gap on the database-heavy scenarios is likely GORM rather than Go itself; this hasn't been tested yet.
- **Docker's default open-file limit is 1,024.** That caps the Erlang VM at about 980 sockets. Every app here runs with `--ulimit nofile=65536:65536`.
