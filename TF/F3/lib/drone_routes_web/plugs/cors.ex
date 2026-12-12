defmodule DroneRoutesWeb.Plugs.CORS do
  @moduledoc """
  Plug adding Cross-Origin Resource Sharing (CORS) headers to API responses
  and responding to `OPTIONS` preflight requests.
  """

  import Plug.Conn

  @behaviour Plug

  @impl true
  @spec init(Plug.opts()) :: Plug.opts()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), Plug.opts()) :: Plug.Conn.t()
  def call(%Plug.Conn{request_path: "/api" <> _rest} = conn, _opts) do
    conn =
      conn
      |> put_resp_header("access-control-allow-origin", "*")
      |> put_resp_header("access-control-allow-methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
      |> put_resp_header("access-control-allow-headers", "authorization, content-type, accept")

    if conn.method == "OPTIONS" do
      conn
      |> send_resp(:no_content, "")
      |> halt()
    else
      conn
    end
  end

  def call(conn, _opts), do: conn
end
