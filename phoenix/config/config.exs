import Config

config :bench, ecto_repos: [Bench.Repo]

config :bench, BenchWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  render_errors: [formats: [json: BenchWeb.ErrorJSON], layout: false],
  pubsub_server: Bench.PubSub

config :phoenix, :json_library, Jason
config :phoenix, :logger, false
config :logger, level: :warning
