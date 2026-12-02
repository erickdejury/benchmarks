defmodule Bench.Application do
  use Application

  @impl true
  def start(_type, _args) do
    secret = Application.fetch_env!(:bench, :jwt_secret)
    :persistent_term.put(:bench_jwt_signer, Joken.Signer.create("HS256", secret))

    children = [
      Bench.Repo,
      {Phoenix.PubSub, name: Bench.PubSub},
      BenchWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Bench.Supervisor)
  end
end
