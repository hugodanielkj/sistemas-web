defmodule DroneRoutes.Maps.IrrigationPoint do
  @moduledoc """
  Ecto schema representing a single irrigation coordinate belonging to a map.

  Points are ordered by `position` (0-indexed) and can only be created,
  modified, or deleted through their parent `DroneRoutes.Maps.Map`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Maps.Map, as: OperationMap

  @type t :: %__MODULE__{
          id: integer() | nil,
          position: integer() | nil,
          x: float() | nil,
          y: float() | nil,
          map_id: integer() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "irrigation_points" do
    field :position, :integer
    field :x, :float
    field :y, :float

    belongs_to :map, OperationMap

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset for an irrigation point within a map.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(point, attrs) do
    point
    |> cast(attrs, [:x, :y, :position])
    |> validate_required([:x, :y, :position], message: "é obrigatório")
    |> validate_number(:position, greater_than_or_equal_to: 0)
  end
end
