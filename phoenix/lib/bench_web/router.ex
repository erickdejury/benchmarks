defmodule BenchWeb.Router do
  use Phoenix.Router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :auth do
    plug BenchWeb.Auth
  end

  scope "/", BenchWeb do
    pipe_through :api
    get "/health", ApiController, :health
    get "/parts", ApiController, :parts
    get "/parts/:id", ApiController, :part
    get "/queries", ApiController, :queries
    post "/broadcast", ApiController, :broadcast
  end

  scope "/", BenchWeb do
    pipe_through [:api, :auth]
    post "/orders", OrderController, :create
    get "/me/orders", OrderController, :index
  end
end
