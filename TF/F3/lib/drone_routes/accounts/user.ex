defmodule DroneRoutes.Accounts.User do
  @moduledoc """
  Ecto schema representing an authenticated system user.

  Stores only the password hash (`password_hash`) in PostgreSQL; the plaintext
  `password` field is strictly virtual and redacted.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Fleet.Drone
  alias DroneRoutes.Maps.Map, as: OperationMap
  alias DroneRoutes.Missions.Mission

  @type t :: %__MODULE__{
          id: integer() | nil,
          name: String.t() | nil,
          password: String.t() | nil,
          password_hash: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "users" do
    field :name, :string
    field :password, :string, virtual: true, redact: true
    field :password_hash, :string, redact: true

    has_many :drones, Drone
    has_many :maps, OperationMap
    has_many :missions, Mission

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a registration changeset validating user name, password length,
  uniqueness, and computing the secure password hash.
  """
  @spec registration_changeset(t(), map()) :: Ecto.Changeset.t()
  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :password])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name, :password], message: "é obrigatório")
    |> validate_length(:name, min: 2, max: 80, message: "deve ter entre 2 e 80 caracteres")
    |> validate_length(:password, min: 6, max: 128, message: "deve ter entre 6 e 128 caracteres")
    |> unique_constraint(:name, message: "já está cadastrado")
    |> put_password_hash()
  end

  defp put_password_hash(
         %Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset
       ) do
    changeset
    |> put_change(:password_hash, Pbkdf2.hash_pwd_salt(password))
    |> delete_change(:password)
  end

  defp put_password_hash(changeset), do: changeset
end
