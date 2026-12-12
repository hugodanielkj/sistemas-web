defmodule DroneRoutesWeb.Router do
  @moduledoc """
  HTTP router defining browser web routes (integrated F1 interface) and the
  authenticated JSON REST API under `/api`.
  """

  use DroneRoutesWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {DroneRoutesWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :api_auth do
    plug DroneRoutesWeb.Plugs.Authenticate
  end

  scope "/", DroneRoutesWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/drones", PageController, :drones
    get "/mapas", PageController, :mapas
    get "/missoes", PageController, :missoes
    get "/missoes/:id", PageController, :missao_detalhe
  end

  scope "/api", DroneRoutesWeb.Api do
    pipe_through :api

    post "/auth/register", AuthController, :register
    post "/auth/login", AuthController, :login
  end

  scope "/api", DroneRoutesWeb.Api do
    pipe_through [:api, :api_auth]

    get "/auth/me", AuthController, :me
    resources "/drones", DroneController, except: [:new, :edit]
    resources "/maps", MapController, except: [:new, :edit]
    resources "/missions", MissionController, only: [:index, :show, :create]
  end

  if Application.compile_env(:drone_routes, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: DroneRoutesWeb.Telemetry
    end
  end
end
