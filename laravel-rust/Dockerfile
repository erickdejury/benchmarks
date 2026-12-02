FROM debian:bookworm-slim
WORKDIR /app
# The broadcaster HTTP client (rustls) refuses to start without a system CA bundle...
COPY --from=rust:1-slim-bookworm /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY target/release/bench-laravel-rust /app/bench
COPY entrypoint.sh /app/entrypoint.sh
ENV APP_ENV=production APP_DEBUG=false LOG_LEVEL=warn SERVER_HOST=0.0.0.0 \
    BROADCAST_CONNECTION=reverb REVERB_APP_ID=bench REVERB_APP_KEY=bench-key REVERB_APP_SECRET=bench-reverb-secret \
    REVERB_HOST=127.0.0.1 REVERB_PORT=8081 REVERB_SCHEME=http \
    REVERB_SERVER_HOST=0.0.0.0 REVERB_SERVER_PORT=8081
EXPOSE 8080 8081
ENTRYPOINT ["/app/entrypoint.sh"]
