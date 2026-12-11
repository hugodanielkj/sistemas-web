defmodule DroneRoutes.Missions.MissionLeg do
  @moduledoc """
  Ecto schema representing a single flight leg (perna de voo) within a mission.

  Each leg departs from the map's charging station, visits the ordered sequence
  of irrigation point indices in `point_indices`, and returns to the charging
  station without exceeding the drone's battery capacity.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Missions.Mission

  @type t :: %__MODULE__{
          id: integer() | nil,
          leg_order: integer() | nil,
          point_indices: [integer()] | nil,
          consumo: float() | nil,
          distancia: float() | nil,
          tempo: float() | nil,
          mission_id: integer() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "mission_legs" do
    field :leg_order, :integer
    field :point_indices, {:array, :integer}
    field :consumo, :float
    field :distancia, :float
    field :tempo, :float

    belongs_to :mission, Mission

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset for a calculated mission flight leg.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(leg, attrs) do
    leg
    |> cast(attrs, [:leg_order, :point_indices, :consumo, :distancia, :tempo])
    |> validate_required([:leg_order, :point_indices, :consumo, :distancia, :tempo])
    |> validate_number(:leg_order, greater_than_or_equal_to: 1)
    |> validate_number(:consumo, greater_than: 0)
    |> validate_number(:distancia, greater_than_or_equal_to: 0)
    |> validate_number(:tempo, greater_than: 0)
  end
end
