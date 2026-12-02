defmodule BenchWeb.ApiController do
  use Phoenix.Controller, formats: [:json]
  alias Bench.Shop
  alias BenchWeb.PartJSON

  def health(conn, _), do: json(conn, %{status: "ok"})

  def part(conn, %{"id" => id}) do
    with {id, ""} <- Integer.parse(id), %{} = p <- Shop.get_part(id) do
      json(conn, PartJSON.part(p))
    else
      _ -> conn |> put_status(404) |> json(%{error: "not_found"})
    end
  end

  def parts(conn, params) do
    page = params |> Map.get("page") |> int(1) |> max(1)
    data = params |> Map.get("brand", "") |> Shop.list_parts(page) |> Enum.map(&PartJSON.with_store/1)
    json(conn, %{page: page, data: data})
  end

  def queries(conn, params) do
    n = params |> Map.get("n") |> int(1) |> min(50) |> max(1)
    json(conn, Enum.map(1..n, fn _ -> PartJSON.part(Shop.get_part(:rand.uniform(100_000))) end))
  end

  def broadcast(conn, %{"t" => t}) when is_number(t) do
    BenchWeb.Endpoint.broadcast!("bench", "ping", %{t: t})
    conn |> put_status(202) |> json(%{status: "accepted"})
  end

  def broadcast(conn, _), do: conn |> put_status(422) |> json(%{error: "invalid"})

  defp int(nil, d), do: d

  defp int(v, d) do
    case Integer.parse(v) do
      {i, ""} -> i
      _ -> d
    end
  end
end

defmodule BenchWeb.OrderController do
  use Phoenix.Controller, formats: [:json]
  alias Bench.Shop

  def create(conn, params) do
    with {:ok, attrs} <- Shop.validate_order(params),
         {:ok, o} <- Shop.place_order(conn.assigns.user_id, attrs) do
      conn
      |> put_status(201)
      |> json(%{
        id: o.id,
        user_id: o.user_id,
        part_id: o.part_id,
        quantity: o.quantity,
        total_cents: o.total_cents,
        currency: o.currency,
        status: o.status
      })
    else
      {:error, %Ecto.Changeset{} = cs} ->
        errors = Ecto.Changeset.traverse_errors(cs, fn {msg, _} -> msg end)
        conn |> put_status(422) |> json(%{error: "invalid", fields: errors})

      {:error, :not_found} ->
        conn |> put_status(404) |> json(%{error: "not_found"})

      {:error, :insufficient_stock} ->
        conn |> put_status(409) |> json(%{error: "insufficient_stock"})
    end
  end

  def index(conn, _), do: json(conn, %{data: Shop.my_orders(conn.assigns.user_id)})
end
