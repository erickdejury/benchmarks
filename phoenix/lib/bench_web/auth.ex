defmodule BenchWeb.Token do
  use Joken.Config

  @impl true
  def token_config, do: default_claims(skip: [:aud, :iss, :jti, :nbf])
end

defmodule BenchWeb.Auth do
  @behaviour Plug
  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, %{"sub" => sub}} <-
           BenchWeb.Token.verify_and_validate(token, :persistent_term.get(:bench_jwt_signer)),
         {id, ""} <- Integer.parse(to_string(sub)) do
      assign(conn, :user_id, id)
    else
      _ ->
        conn
        |> put_status(401)
        |> Phoenix.Controller.json(%{error: "unauthorized"})
        |> halt()
    end
  end
end
