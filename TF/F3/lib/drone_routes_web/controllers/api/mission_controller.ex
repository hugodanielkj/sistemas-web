defmodule DroneRoutesWeb.Api.MissionController do
  @moduledoc """
  Thin REST controller managing optimized route mission listing, detailed lookup,
  and deterministic calculation for `(drone, map)` pairs.
  """

  use DroneRoutesWeb, :controller

  alias DroneRoutes.Missions

  action_fallback DroneRoutesWeb.Api.FallbackController

  @doc """
  Lists all active missions belonging to the authenticated user.
  """
  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    missions = Missions.list_missions(conn.assigns.current_user.id)
    render(conn, :index, missions: missions)
  end

  @doc """
  Returns complete details of a specific active mission belonging to the user.
  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def show(conn, %{"id" => id}) do
    with {:ok, mission} <- Missions.get_mission(conn.assigns.current_user.id, id) do
      render(conn, :show, mission: mission)
    end
  end

  @doc """
  Calculates, reuses, or recalculates the optimized route mission for a
  `(drone_id, map_id)` pair owned by the authenticated user.
  """
  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def create(conn, params) do
    with {:ok, drone_id, map_id} <- extract_pair_ids(params),
         {:ok, mission, status} <-
           Missions.calculate_mission(conn.assigns.current_user.id, drone_id, map_id) do
      http_status = if status == :created, do: :created, else: :ok

      conn
      |> put_status(http_status)
      |> render(:show, mission: mission, status: status)
    end
  end

  defp extract_pair_ids(params) do
    drone_id = Map.get(params, "drone_id") || Map.get(params, "droneId")
    map_id = Map.get(params, "map_id") || Map.get(params, "mapa_id") || Map.get(params, "mapaId")

    if is_nil(drone_id) or is_nil(map_id) do
      {:error, :bad_request}
    else
      {:ok, drone_id, map_id}
    end
  end
end
