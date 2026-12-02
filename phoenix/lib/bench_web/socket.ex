defmodule BenchWeb.UserSocket do
  use Phoenix.Socket

  channel "bench", BenchWeb.BenchChannel

  @impl true
  def connect(_params, socket, _info), do: {:ok, socket}

  @impl true
  def id(_socket), do: nil
end

defmodule BenchWeb.BenchChannel do
  use Phoenix.Channel

  @impl true
  def join("bench", _payload, socket), do: {:ok, socket}
end
