defmodule BenchWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :bench

  socket "/socket", BenchWeb.UserSocket, websocket: [check_origin: false], longpoll: false

  plug Plug.Parsers, parsers: [:json], pass: ["application/json"], json_decoder: Jason
  plug BenchWeb.Router
end
