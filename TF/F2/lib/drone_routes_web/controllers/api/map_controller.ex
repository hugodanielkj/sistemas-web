defmodule DroneRoutesWeb.Api.MapController do
  @moduledoc """
  Thin REST controller managing operation maps and their nested irrigation points
  scoped to the authenticated user.
  """

  use DroneRoutesWeb, :controller

  alias DroneRoutes.Maps

  action_fallback DroneRoutesWeb.Api.FallbackController

  @doc """
  Lists all maps owned by the authenticated user.
  """
  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    maps = Maps.list_maps(conn.assigns.current_user.id)
    render(conn, :index, maps: maps)
  end

  @doc """
  Returns a single map owned by the authenticated user.
  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def show(conn, %{"id" => id}) do
    with {:ok, map} <- Maps.get_map(conn.assigns.current_user.id, id) do
      render(conn, :show, map: map)
    end
  end

  @doc """
  Creates a new map together with its irrigation points.
  """
  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def create(conn, params) do
    attrs = Map.get(params, "map", params)

    with {:ok, map} <- Maps.create_map(conn.assigns.current_user.id, attrs) do
      conn
      |> put_status(:created)
      |> render(:show, map: map)
    end
  end

  @doc """
  Updates an existing map and its irrigation points, deactivating associated missions.
  """
  @spec update(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def update(conn, %{"id" => id} = params) do
    attrs = Map.get(params, "map", params)

    with {:ok, map} <- Maps.update_map(conn.assigns.current_user.id, id, attrs) do
      render(conn, :show, map: map)
    end
  end

  @doc """
  Deletes a map owned by the authenticated user.
  """
  @spec delete(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def delete(conn, %{"id" => id}) do
    with {:ok, _map} <- Maps.delete_map(conn.assigns.current_user.id, id) do
      send_resp(conn, :no_content, "")
    end
  end
end
