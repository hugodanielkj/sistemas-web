defmodule DroneRoutesWeb.Api.DroneController do
  @moduledoc """
  Thin REST controller managing irrigation drones scoped to the authenticated user.
  """

  use DroneRoutesWeb, :controller

  alias DroneRoutes.Fleet

  action_fallback DroneRoutesWeb.Api.FallbackController

  @doc """
  Lists all drones owned by the authenticated user.
  """
  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    drones = Fleet.list_drones(conn.assigns.current_user.id)
    render(conn, :index, drones: drones)
  end

  @doc """
  Returns a single drone owned by the authenticated user.
  """
  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def show(conn, %{"id" => id}) do
    with {:ok, drone} <- Fleet.get_drone(conn.assigns.current_user.id, id) do
      render(conn, :show, drone: drone)
    end
  end

  @doc """
  Creates a new drone for the authenticated user.
  """
  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def create(conn, params) do
    attrs = Map.get(params, "drone", params)

    with {:ok, drone} <- Fleet.create_drone(conn.assigns.current_user.id, attrs) do
      conn
      |> put_status(:created)
      |> render(:show, drone: drone)
    end
  end

  @doc """
  Updates an existing drone owned by the authenticated user and deactivates its missions.
  """
  @spec update(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def update(conn, %{"id" => id} = params) do
    attrs = Map.get(params, "drone", params)

    with {:ok, drone} <- Fleet.update_drone(conn.assigns.current_user.id, id, attrs) do
      render(conn, :show, drone: drone)
    end
  end

  @doc """
  Deletes a drone owned by the authenticated user.
  """
  @spec delete(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def delete(conn, %{"id" => id}) do
    with {:ok, _drone} <- Fleet.delete_drone(conn.assigns.current_user.id, id) do
      send_resp(conn, :no_content, "")
    end
  end
end
