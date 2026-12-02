defmodule Bench.Shop do
  import Ecto.Query
  import Ecto.Changeset
  alias Bench.{Repo, Part, Order}

  def get_part(id), do: Repo.get(Part, id)

  def list_parts(brand, page) do
    from(p in Part,
      join: s in assoc(p, :store),
      where: p.brand == ^brand,
      order_by: [desc: p.id],
      limit: 20,
      offset: ^((page - 1) * 20),
      preload: [store: s]
    )
    |> Repo.all()
  end

  def my_orders(user_id) do
    from(o in Order,
      join: p in assoc(o, :part),
      where: o.user_id == ^user_id,
      order_by: [desc: o.id],
      limit: 20,
      select: %{
        id: o.id,
        part_id: o.part_id,
        part_name: p.name,
        quantity: o.quantity,
        total_cents: o.total_cents,
        currency: o.currency,
        status: o.status
      }
    )
    |> Repo.all()
  end

  @types %{part_id: :integer, quantity: :integer}

  def validate_order(params) do
    {%{}, @types}
    |> cast(params, Map.keys(@types))
    |> validate_required([:part_id, :quantity])
    |> validate_number(:part_id, greater_than: 0)
    |> validate_number(:quantity, greater_than_or_equal_to: 1, less_than_or_equal_to: 10)
    |> apply_action(:insert)
  end

  def place_order(user_id, %{part_id: part_id, quantity: qty}) do
    Repo.transaction(fn ->
      part = Repo.one(from p in Part, where: p.id == ^part_id, lock: "FOR UPDATE")

      cond do
        is_nil(part) ->
          Repo.rollback(:not_found)

        part.stock < qty ->
          Repo.rollback(:insufficient_stock)

        true ->
          part |> change(stock: part.stock - qty) |> Repo.update!()

          Repo.insert!(%Order{
            user_id: user_id,
            part_id: part.id,
            quantity: qty,
            total_cents: part.price_cents * qty,
            currency: part.currency,
            status: "placed"
          })
      end
    end)
  end
end
