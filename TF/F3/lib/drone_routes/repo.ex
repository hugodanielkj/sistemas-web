defmodule DroneRoutes.Repo do
  use Ecto.Repo,
    otp_app: :drone_routes,
    adapter: Ecto.Adapters.Postgres
end
