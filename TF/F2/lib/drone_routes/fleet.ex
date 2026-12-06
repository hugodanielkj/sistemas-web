defmodule DroneRoutes.Fleet do
  @moduledoc """
  The Fleet context.

  Manages CRUD operations for irrigation drones scoped strictly to their
  authenticated owner. Updating a drone atomically deactivates all missions
  associated with it so they are recalculated on the next request.
  """

  import Ecto.Query

  alias DroneRoutes.Fleet.Drone
  alias DroneRoutes.Missions.Mission
  alias DroneRoutes.Repo

  @doc """
  Lists all drones belonging to the given user, ordered by creation id.
  """
  @spec list_drones(integer()) :: [Drone.t()]
  def list_drones(user_id) when is_integer(user_id) do
    from(d in Drone, where: d.user_id == ^user_id, order_by: [asc: d.id])
    |> Repo.all()
  end

  @doc """
  Fetches a single drone belonging to the given user.
  """
  @spec get_drone(integer(), integer() | String.t()) :: {:ok, Drone.t()} | {:error, :not_found}
  def get_drone(user_id, id) when is_integer(user_id) do
    with {:ok, parsed_id} <- parse_id(id) do
      fetch_drone(user_id, parsed_id)
    end
  end

  @doc """
  Creates a new drone owned by the given user.
  """
  @spec create_drone(integer(), map()) :: {:ok, Drone.t()} | {:error, Ecto.Changeset.t()}
  def create_drone(user_id, attrs) when is_integer(user_id) and is_map(attrs) do
    %Drone{user_id: user_id}
    |> Drone.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates an existing drone owned by the user and deactivates any missions
  linked to that drone inside a database transaction.
  """
  @spec update_drone(integer(), integer() | String.t(), map()) ::
          {:ok, Drone.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def update_drone(user_id, id, attrs) when is_integer(user_id) and is_map(attrs) do
    with {:ok, drone} <- get_drone(user_id, id) do
      Repo.transaction(fn ->
        case drone |> Drone.changeset(attrs) |> Repo.update() do
          {:ok, updated_drone} ->
            deactivate_drone_missions(updated_drone.id)
            updated_drone

          {:error, changeset} ->
            Repo.rollback(changeset)
        end
      end)
    end
  end

  @doc """
  Deletes a drone owned by the given user.
  """
  @spec delete_drone(integer(), integer() | String.t()) ::
          {:ok, Drone.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def delete_drone(user_id, id) when is_integer(user_id) do
    with {:ok, drone} <- get_drone(user_id, id) do
      Repo.delete(drone)
    end
  end

  defp deactivate_drone_missions(drone_id) do
    from(m in Mission, where: m.drone_id == ^drone_id and m.active == true)
    |> Repo.update_all(set: [active: false, updated_at: DateTime.utc_now(:second)])
  end

  defp fetch_drone(user_id, drone_id) do
    case Repo.get_by(Drone, id: drone_id, user_id: user_id) do
      %Drone{} = drone -> {:ok, drone}
      nil -> {:error, :not_found}
    end
  end

  defp parse_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {parsed, ""} when parsed > 0 -> {:ok, parsed}
      _ -> {:error, :not_found}
    end
  end

  defp parse_id(_id), do: {:error, :not_found}
end
