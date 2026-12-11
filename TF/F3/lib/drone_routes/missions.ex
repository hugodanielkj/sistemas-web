defmodule DroneRoutes.Missions do
  @moduledoc """
  The Missions context.

  Coordinates deterministic route calculation, persistence, caching/reuse for
  repeated `(drone, map)` requests, and recalculation/reactivation whenever a
  previously edited drone or map deactivated an existing mission.
  """

  import Ecto.Query

  alias DroneRoutes.Fleet
  alias DroneRoutes.Maps
  alias DroneRoutes.Maps.IrrigationPoint
  alias DroneRoutes.Missions.{Mission, MissionLeg, RouteOptimizer}
  alias DroneRoutes.Params
  alias DroneRoutes.Repo

  @type calculate_status :: :created | :reused | :recalculated

  @doc """
  Lists all active missions belonging to the given user with associated drone,
  map (including ordered irrigation points), and ordered flight legs.
  """
  @spec list_missions(integer()) :: [Mission.t()]
  def list_missions(user_id) when is_integer(user_id) do
    legs_query = from(l in MissionLeg, order_by: [asc: l.leg_order])
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])

    from(m in Mission,
      where: m.user_id == ^user_id and m.active == true,
      order_by: [desc: m.updated_at, asc: m.id],
      preload: [:drone, map: [irrigation_points: ^points_query], legs: ^legs_query]
    )
    |> Repo.all()
  end

  @doc """
  Fetches a specific active mission belonging to the given user with full details.
  """
  @spec get_mission(integer(), integer() | String.t()) ::
          {:ok, Mission.t()} | {:error, :not_found}
  def get_mission(user_id, id) when is_integer(user_id) do
    with {:ok, parsed_id} <- Params.parse_positive_id(id) do
      fetch_active_mission(user_id, parsed_id)
    end
  end

  @doc """
  Calculates or reuses the optimal route mission for a `(drone_id, map_id)` pair
  owned by the authenticated user.

  - If an active mission already exists for the pair, returns `{:ok, mission, :reused}`.
  - If an inactive mission exists (drone or map was edited), recalculates, updates,
    reactivates it, and returns `{:ok, mission, :recalculated}`.
  - Otherwise computes and persists a new active mission, returning `{:ok, mission, :created}`.
  """
  @spec calculate_mission(integer(), integer() | String.t(), integer() | String.t()) ::
          {:ok, Mission.t(), calculate_status()}
          | {:error,
             :drone_not_found | :map_not_found | {:infeasible_route, map()} | Ecto.Changeset.t()}
  def calculate_mission(user_id, drone_id, map_id) when is_integer(user_id) do
    with {:ok, drone} <- fetch_owned_drone(user_id, drone_id),
         {:ok, map} <- fetch_owned_map(user_id, map_id) do
      resolve_mission_for_pair(user_id, drone, map)
    end
  end

  defp resolve_mission_for_pair(user_id, drone, map) do
    case Repo.get_by(Mission, user_id: user_id, drone_id: drone.id, map_id: map.id) do
      %Mission{active: true} = existing ->
        {:ok, preload_mission(existing), :reused}

      %Mission{active: false} = inactive ->
        recalculate_and_reactivate(inactive, drone, map)

      nil ->
        calculate_and_create(user_id, drone, map)
    end
  end

  defp calculate_and_create(user_id, drone, map) do
    with {:ok, result} <- RouteOptimizer.optimize(drone, map) do
      attrs = build_mission_attrs(drone.id, map.id, result)

      case %Mission{user_id: user_id} |> Mission.changeset(attrs) |> Repo.insert() do
        {:ok, mission} ->
          {:ok, preload_mission(mission), :created}

        {:error, changeset} ->
          recover_concurrent_mission(user_id, drone.id, map.id, changeset)
      end
    end
  end

  defp recover_concurrent_mission(user_id, drone_id, map_id, changeset) do
    case Repo.get_by(Mission, user_id: user_id, drone_id: drone_id, map_id: map_id, active: true) do
      %Mission{} = existing -> {:ok, preload_mission(existing), :reused}
      nil -> {:error, changeset}
    end
  end

  defp recalculate_and_reactivate(existing_mission, drone, map) do
    with {:ok, result} <- RouteOptimizer.optimize(drone, map) do
      attrs = build_mission_attrs(drone.id, map.id, result)

      tx_result =
        Repo.transaction(fn ->
          from(l in MissionLeg, where: l.mission_id == ^existing_mission.id)
          |> Repo.delete_all()

          fresh_mission = %{existing_mission | legs: []}

          case fresh_mission |> Mission.changeset(attrs) |> Repo.update() do
            {:ok, updated} -> preload_mission(updated)
            {:error, changeset} -> Repo.rollback(changeset)
          end
        end)

      case tx_result do
        {:ok, updated_mission} -> {:ok, updated_mission, :recalculated}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  defp build_mission_attrs(drone_id, map_id, result) do
    legs_attrs =
      result.legs
      |> Enum.with_index(1)
      |> Enum.map(fn {leg, order} ->
        %{
          leg_order: order,
          point_indices: leg.point_indices,
          consumo: leg.consumo,
          distancia: leg.distancia,
          tempo: leg.tempo
        }
      end)

    %{
      active: true,
      drone_id: drone_id,
      map_id: map_id,
      consumo_total: result.consumo_total,
      distancia_total: result.distancia_total,
      tempo_total: result.tempo_total,
      legs: legs_attrs
    }
  end

  defp fetch_owned_drone(user_id, drone_id) do
    case Fleet.get_drone(user_id, drone_id) do
      {:ok, drone} -> {:ok, drone}
      {:error, :not_found} -> {:error, :drone_not_found}
    end
  end

  defp fetch_owned_map(user_id, map_id) do
    case Maps.get_map(user_id, map_id) do
      {:ok, map} -> {:ok, map}
      {:error, :not_found} -> {:error, :map_not_found}
    end
  end

  defp fetch_active_mission(user_id, mission_id) do
    legs_query = from(l in MissionLeg, order_by: [asc: l.leg_order])
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])

    query =
      from(m in Mission,
        where: m.id == ^mission_id and m.user_id == ^user_id and m.active == true,
        preload: [:drone, map: [irrigation_points: ^points_query], legs: ^legs_query]
      )

    case Repo.one(query) do
      %Mission{} = mission -> {:ok, mission}
      nil -> {:error, :not_found}
    end
  end

  defp preload_mission(mission) do
    legs_query = from(l in MissionLeg, order_by: [asc: l.leg_order])
    points_query = from(p in IrrigationPoint, order_by: [asc: p.position])

    Repo.preload(
      mission,
      [:drone, map: [irrigation_points: points_query], legs: legs_query],
      force: true
    )
  end
end
