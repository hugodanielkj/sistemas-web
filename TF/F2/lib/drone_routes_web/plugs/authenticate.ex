defmodule DroneRoutesWeb.Plugs.Authenticate do
  @moduledoc """
  Authentication Plug for protected REST API routes.

  Extracts the `Authorization: Bearer <jwt>` header, validates the JWT via
  `DroneRoutes.Accounts.get_user_from_token/1`, and assigns `:current_user` to
  the connection. Halts with HTTP `401 Unauthorized` when missing or invalid.
  """

  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  alias DroneRoutes.Accounts

  @behaviour Plug

  @impl true
  @spec init(Plug.opts()) :: Plug.opts()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), Plug.opts()) :: Plug.Conn.t()
  def call(conn, _opts) do
    case extract_and_verify_user(conn) do
      {:ok, user} ->
        assign(conn, :current_user, user)

      {:error, :unauthorized} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Não autenticado. Informe um token de acesso válido."})
        |> halt()
    end
  end

  defp extract_and_verify_user(conn) do
    with {:ok, token} <- extract_bearer_token(conn) do
      Accounts.get_user_from_token(token)
    end
  end

  defp extract_bearer_token(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] when byte_size(token) > 0 -> {:ok, String.trim(token)}
      _ -> {:error, :unauthorized}
    end
  end
end
