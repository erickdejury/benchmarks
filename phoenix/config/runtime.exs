import Config

if config_env() == :prod do
  config :bench, Bench.Repo,
    url: System.fetch_env!("DATABASE_URL"),
    pool_size: String.to_integer(System.get_env("POOL_SIZE", "10"))

  config :bench, BenchWeb.Endpoint,
    server: true,
    http: [ip: {0, 0, 0, 0}, port: String.to_integer(System.get_env("PORT", "8080"))],
    secret_key_base: String.duplicate("benchbench", 8)

  config :bench, :jwt_secret, System.fetch_env!("JWT_SECRET")
end
