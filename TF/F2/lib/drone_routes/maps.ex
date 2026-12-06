defmodule DroneRoutes.Maps do
  @moduledoc """
  The Maps context.

  Manages CRUD operations for operation maps and their irrigation points scoped
  to the authenticated user. Irrigation points and the charging station can only
  be altered through operations on their parent map. Updating a map atomically
  deactivates all associated missions so they are recalculated on next request.
  """

  import Ecto.Query

  alias DroneRoutes.Maps.IrrigationPoint
  alias DroneRoutes.Maps.Map, as: OperationMap
  alias DroneRoutes.Missions.Mission
  alias DroneRoutes.Repo

  @doc """
  Lists all maps belonging to the user with irrigation points ordered by position.
  """
  @spec list_maps(integer()) :: [OperationMap.t()]
  def list_maps(user_id) when is_integer(user_id) do
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])

    from(m in OperationMap,
      where: m.user_id == ^user_id,
      order_by: [asc: m.id],
      preload: [irrigation_points: ^points_query]
    )
    |> Repo.all()
  end

  @doc """
  Fetches a single map belonging to the user with ordered irrigation points.
  """
  @spec get_map(integer(), integer() | String.t()) ::
          {:ok, OperationMap.t()} | {:error, :not_found}
  def get_map(user_id, id) when is_integer(user_id) do
    with {:ok, parsed_id} <- parse_id(id) do
      fetch_map(user_id, parsed_id)
    end
  end

  @doc """
  Creates a new map together with its validated irrigation points.
  """
  @spec create_map(integer(), map()) :: {:ok, OperationMap.t()} | {:error, Ecto.Changeset.t()}
  def create_map(user_id, attrs) when is_integer(user_id) and is_map(attrs) do
    changeset = OperationMap.changeset(%OperationMap{user_id: user_id}, attrs)

    case Repo.insert(changeset) do
      {:ok, map} -> {:ok, preload_ordered_points(map)}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @doc """
  Updates an existing map and replaces its irrigation points inside a single
  transaction, deactivating all missions linked to the map.
  """
  @spec update_map(integer(), integer() | String.t(), map()) ::
          {:ok, OperationMap.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def update_map(user_id, id, attrs) when is_integer(user_id) and is_map(attrs) do
    with {:ok, existing_map} <- get_map(user_id, id) do
      changeset = OperationMap.changeset(existing_map, attrs)

      if changeset.valid? do
        persist_map_update(existing_map, attrs)
      else
        {:error, %{changeset | action: :update}}
      end
    end
  end

  @doc """
  Deletes a map (and cascades removal of its irrigation points and missions).
  """
  @spec delete_map(integer(), integer() | String.t()) ::
          {:ok, OperationMap.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def delete_map(user_id, id) when is_integer(user_id) do
    with {:ok, map} <- get_map(user_id, id) do
      Repo.delete(map)
    end
  end

  defp persist_map_update(existing_map, attrs) do
    Repo.transaction(fn ->
      from(p in IrrigationPoint, where: p.map_id == ^existing_map.id)
      |> Repo.delete_all()

      fresh_map = %{existing_map | irrigation_points: []}

      case fresh_map |> OperationMap.changeset(attrs) |> Repo.update() do
        {:ok, updated_map} ->
          deactivate_map_missions(updated_map.id)
          preload_ordered_points(updated_map)

        {:error, changeset} ->
          Repo.rollback(changeset)
      end
    end)
  end

  defp deactivate_map_missions(map_id) do
    from(m in Mission, where: m.map_id == ^map_id and m.active == true)
    |> Repo.update_all(set: [active: false, updated_at: DateTime.utc_now(:second)])
  end

  defp fetch_map(user_id, map_id) do
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])

    query =
      from(m in OperationMap,
        where: m.id == ^map_id and m.user_id == ^user_id,
        preload: [irrigation_points: ^points_query]
      )

    case Repo.one(query) do
      %OperationMap{} = map -> {:ok, map}
      nil -> {:error, :not_found}
    end
  end

  defp preload_ordered_points(map) do
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])
    Repo.preload(map, [irrigation_points: points_query], force: true)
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
