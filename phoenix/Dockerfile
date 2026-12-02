FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 ca-certificates \
  && rm -rf /var/lib/apt/lists/*
ENV LANG=C.UTF-8
WORKDIR /app
COPY --chown=nobody:nogroup _build/prod/rel/bench /app
USER nobody
EXPOSE 8080
CMD ["/app/bin/bench", "start"]
