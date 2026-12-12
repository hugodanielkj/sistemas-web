# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :drone_routes,
  ecto_repos: [DroneRoutes.Repo],
  generators: [timestamp_type: :utc_datetime]

# Configure the endpoint
config :drone_routes, DroneRoutesWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: DroneRoutesWeb.ErrorHTML, json: DroneRoutesWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: DroneRoutes.PubSub,
  live_view: [signing_salt: "oLM16AWd"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  drone_routes: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Configure JWT signing secret (overridden via JWT_SECRET in production)
config :drone_routes,
       :jwt_secret,
       "drone_routes_dev_jwt_secret_change_in_production_64_bytes_minimum_key"

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
