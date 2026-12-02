defmodule Bench.Store do
  use Ecto.Schema

  schema "stores" do
    field :name, :string
    field :city, :string
  end
end

defmodule Bench.Part do
  use Ecto.Schema

  schema "parts" do
    belongs_to :store, Bench.Store
    field :name, :string
    field :sku, :string
    field :brand, :string
    field :price_cents, :integer
    field :currency, :string
    field :stock, :integer
    timestamps(type: :utc_datetime_usec, inserted_at: :created_at)
  end
end

defmodule Bench.Order do
  use Ecto.Schema

  schema "orders" do
    field :user_id, :integer
    belongs_to :part, Bench.Part
    field :quantity, :integer
    field :total_cents, :integer
    field :currency, :string
    field :status, :string
    timestamps(type: :utc_datetime_usec, inserted_at: :created_at, updated_at: false)
  end
end
