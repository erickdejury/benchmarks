#!/bin/sh
# Reverb runs as its own process (the framework's `reverb:start` command) beside the HTTP server.
export SERVER_PORT="${PORT:-8080}"
/app/bench reverb:start &
exec /app/bench
