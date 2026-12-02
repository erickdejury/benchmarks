# Go bench app
- Go 1.27.4 (golang:1-bookworm), static CGO_ENABLED=0 build (-trimpath -s -w), runtime gcr.io/distroless/static-debian12:nonroot. Binary 27 MB, image 42.9 MB.
- Gin 1.12.0 (release mode, gin.New + Recovery only, no request logger), net/http server.
- Data: GORM 1.31.2 + gorm.io/driver/postgres 1.6.3 (pgx v5.10.0 stdlib, statement cache). Models mapped on existing tables, no AutoMigrate, logger at Error level, SkipDefaultTransaction.
- /parts uses Joins("Store"), /me/orders Joins("Part") (single query each). Orders: db.Transaction + clause.Locking{UPDATE} + Model.Update (sets updated_at) + Create. /queries: n sequential First().
- Pool: SetMaxOpenConns/SetMaxIdleConns = POOL_SIZE. GOMAXPROCS=4 from cgroup (Go >=1.25 native, logged at boot; no automaxprocs).
- Validation: Gin binding (go-playground validator) -> 422 {"error":"invalid","detail"}. JWT: golang-jwt/jwt v5.4.0 HS256 in a Gin middleware, sub string or number.
- Realtime: gorilla/websocket 1.5.3 hub at /ws on 8080; client sends {"event":"subscribe","data":"bench"}, server pushes {"event":"ping","data":{"t":..}} (PreparedMessage fan-out, 64-frame buffer per client, drops on slow consumer).
- Cold build (deps download + compile, 2 CPUs) + image: 62 s.
