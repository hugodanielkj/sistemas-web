defmodule DroneRoutes.Fleet.Drone do
  @moduledoc """
  Ecto schema representing an agricultural irrigation drone owned by a user.

  Physical operational parameters (`consumo`, `velocidade`, `bateria`) are
  strictly validated to be positive numbers.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Accounts.User
  alias DroneRoutes.Missions.Mission

  @type t :: %__MODULE__{
          id: integer() | nil,
          nome: String.t() | nil,
          consumo: float() | nil,
          velocidade: float() | nil,
          bateria: float() | nil,
          user_id: integer() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "drones" do
    field :nome, :string
    field :consumo, :float
    field :velocidade, :float
    field :bateria, :float

    belongs_to :user, User
    has_many :missions, Mission

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset validating drone attributes and ensuring all operational
  parameters are strictly greater than zero.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(drone, attrs) do
    drone
    |> cast(attrs, [:nome, :consumo, :velocidade, :bateria])
    |> update_change(:nome, &String.trim/1)
    |> validate_required([:nome, :consumo, :velocidade, :bateria], message: "é obrigatório")
    |> validate_length(:nome, min: 1, max: 120, message: "deve ter entre 1 e 120 caracteres")
    |> validate_number(:consumo, greater_than: 0, message: "deve ser maior que zero")
    |> validate_number(:velocidade, greater_than: 0, message: "deve ser maior que zero")
    |> validate_number(:bateria, greater_than: 0, message: "deve ser maior que zero")
    |> foreign_key_constraint(:user_id)
  end
end
