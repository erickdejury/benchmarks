# Benchmark app spec (identical in all four frameworks)

Each app lives in `<fw>/`, where `<fw>` is `laravel-rust`, `phoenix`, `nest` or `go`.

## Runtime contract
- Docker image tag `bench-<fw>:latest`, container name `bench-<fw>`, network `bench-net` (exists), listens on **port 8080**.
- Env: `DATABASE_URL=postgres://bench:bench@bench-pg:5432/bench_<fw>`, `JWT_SECRET`, `POOL_SIZE=20`, `PORT=8080`.
- Production build only (Rust `--release`, `MIX_ENV=prod` release, compiled Node with `NODE_ENV=production`).
- Logging: warnings/errors only. NO per-request logging.
- DB pool: exactly `POOL_SIZE` connections total across the whole app.
- Nest only: Node cluster with `WORKERS` env (4 in the HTTP runs), each worker pool = POOL_SIZE / WORKERS. WS test uses WORKERS=1.
- Use the framework's NORMAL data layer: Laravel Rust `#[model]`, Phoenix Ecto, Nest TypeORM (+ express platform), Go GORM (+ Gin). No raw-SQL shortcuts unless the framework's idiomatic way is raw SQL for that thing (row lock `FOR UPDATE` via the ORM's lock API).
- Schema already exists (`db/schema.sql`). Do NOT run migrations that change it. Map models onto these tables.
- JWT: HS256, secret `JWT_SECRET`, claim `sub` = user id (string or int). Use the framework's normal JWT/auth middleware.

## Schema (summary; see db/schema.sql)
users(id, email, name, created_at) · stores(id, name, city, created_at)
parts(id, store_id, name, sku, brand, price_cents, currency, stock, created_at, updated_at)
orders(id, user_id, part_id, quantity, total_cents, currency, status, created_at)
Seed: 1,000 users · 1,000 stores · 100,000 parts (20 brands) · 200,000 orders.

## Endpoints (JSON, exact field names)
Part object: `{id, store_id, name, sku, brand, price_cents, currency, stock}`
1. `GET /health` → 200 `{"status":"ok"}`
2. `GET /parts/:id` → 200 part object · 404 `{"error":"not_found"}` if missing.
3. `GET /parts?brand=<brand>&page=<n>` (page default 1) → 200 `{"page":n,"data":[part + "store":{id,name,city}]}`
   - `WHERE brand = $1 ORDER BY id DESC LIMIT 20 OFFSET (n-1)*20`, store loaded by eager load / join (no N+1).
4. `POST /orders` (Bearer JWT required) body `{"part_id":int,"quantity":int}`
   - 401 `{"error":"unauthorized"}` without/invalid token.
   - 422 `{"error":"invalid", ...}` if part_id not a positive int or quantity not int 1..10.
   - In ONE transaction: lock the part row (`SELECT ... FOR UPDATE`), 404 if missing, 409 `{"error":"insufficient_stock"}` if stock < quantity,
     else decrement stock, set updated_at, insert order (total_cents = price_cents*quantity, currency = part currency, status "placed").
   - 201 `{"id","user_id","part_id","quantity","total_cents","currency","status"}`
5. `GET /me/orders` (Bearer JWT required) → 200 `{"data":[{"id","part_id","part_name","quantity","total_cents","currency","status"}]}`
   - last 20 orders of `sub` ordered by id DESC, part name via eager load/join. 401 without token.
6. `GET /queries?n=<n>` (n clamped 1..50, default 1) → 200 JSON array of n part objects, each fetched by a SEPARATE query for a random id in 1..100000.
7. Realtime (framework-native: Laravel Rust Reverb, Phoenix Channels, Nest WebSocket gateway with `ws` adapter, Go gorilla/websocket hub):
   - clients subscribe to topic/channel `bench`.
   - `POST /broadcast` body `{"t":<number>}` → 202, pushes event `ping` with payload `{"t":<same number>}` to every subscriber.
   - Write `<fw>/k6-ws-adapter.js` (k6 ES module) exporting:
     `wsUrl(host)` → full ws URL (host is e.g. `bench-<fw>:8080`),
     `onOpen(socket)` → sends whatever subscribe/join frames are needed (and sets up any heartbeat via socket.setInterval),
     `parsePing(data)` → returns the number `t` if the frame is the `ping` event, else null.

## Done means
- `docker run --rm --network bench-net -v $PWD:/b node:22-alpine node /b/contract.mjs http://bench-<fw>:8080` prints `ALL PASS`.
- `<fw>/build.sh` rebuilds the image and `<fw>/run.sh` starts the container with the caps below.
- `<fw>/NOTES.md` (≤15 lines): versions, ORM/driver, server (e.g. Bandit/Axum/express), anything the framework could not do idiomatically.

## Resource caps (run.sh)
`docker run -d --name bench-<fw> --network bench-net --cpuset-cpus 4-7 --cpus 4 --memory 8g --memory-swap 8g --ulimit nofile=65536:65536 -e POOL_SIZE=20 ... bench-<fw>:latest`
