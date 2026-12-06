defmodule DroneRoutesWeb.PageController do
  @moduledoc """
  Browser controller serving the integrated F1 web pages backed by the
  authenticated Phoenix REST JSON API.
  """

  use DroneRoutesWeb, :controller

  @doc """
  Renders the login and registration page.
  """
  @spec home(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def home(conn, _params) do
    render(conn, :home, page_title: "Login")
  end

  @doc """
  Renders the drone fleet management page.
  """
  @spec drones(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def drones(conn, _params) do
    render(conn, :drones, page_title: "Drones", active_nav: :drones)
  end

  @doc """
  Renders the operation maps management page.
  """
  @spec mapas(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def mapas(conn, _params) do
    render(conn, :mapas, page_title: "Mapas", active_nav: :mapas)
  end

  @doc """
  Renders the missions listing and route calculation page.
  """
  @spec missoes(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def missoes(conn, _params) do
    render(conn, :missoes, page_title: "Missões", active_nav: :missoes)
  end

  @doc """
  Renders the detailed view for a calculated mission.
  """
  @spec missao_detalhe(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def missao_detalhe(conn, %{"id" => id}) do
    render(conn, :missao_detalhe,
      page_title: "Detalhe da Missão",
      active_nav: :missoes,
      mission_id: id
    )
  end
end
