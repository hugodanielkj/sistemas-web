defmodule DroneRoutes.Missions.Mission do
  @moduledoc """
  Ecto schema representing a calculated optimal irrigation mission for a unique
  `(drone, map)` pair owned by a user.

  When either the drone or map is edited, `active` becomes `false`; the next
  calculation request recomputes the route and reactivates the mission.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Accounts.User
  alias DroneRoutes.Fleet.Drone
  alias DroneRoutes.Maps.Map, as: OperationMap
  alias DroneRoutes.Missions.MissionLeg

  @type t :: %__MODULE__{
          id: integer() | nil,
          active: boolean(),
          consumo_total: float() | nil,
          distancia_total: float() | nil,
          tempo_total: float() | nil,
          user_id: integer() | nil,
          drone_id: integer() | nil,
          map_id: integer() | nil,
          legs: [MissionLeg.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "missions" do
    field :active, :boolean, default: true
    field :consumo_total, :float
    field :distancia_total, :float, default: 0.0
    field :tempo_total, :float, default: 0.0

    belongs_to :user, User
    belongs_to :drone, Drone
    belongs_to :map, OperationMap
    has_many :legs, MissionLeg, on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset for inserting or updating a calculated mission with its legs.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(mission, attrs) do
    mission
    |> cast(attrs, [:active, :consumo_total, :distancia_total, :tempo_total, :drone_id, :map_id])
    |> validate_required([
      :active,
      :consumo_total,
      :distancia_total,
      :tempo_total,
      :drone_id,
      :map_id
    ])
    |> cast_assoc(:legs, required: true, with: &MissionLeg.changeset/2)
    |> unique_constraint([:drone_id, :map_id], name: :missions_unique_drone_map_pair)
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:drone_id)
    |> foreign_key_constraint(:map_id)
  end
end
