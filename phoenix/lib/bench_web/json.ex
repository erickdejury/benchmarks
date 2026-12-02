defmodule BenchWeb.PartJSON do
  def part(p) do
    %{
      id: p.id,
      store_id: p.store_id,
      name: p.name,
      sku: p.sku,
      brand: p.brand,
      price_cents: p.price_cents,
      currency: p.currency,
      stock: p.stock
    }
  end

  def with_store(p), do: Map.put(part(p), :store, %{id: p.store.id, name: p.store.name, city: p.store.city})
end

defmodule BenchWeb.ErrorJSON do
  def render("404.json", _), do: %{error: "not_found"}
  def render(template, _), do: %{error: Phoenix.Controller.status_message_from_template(template)}
end
