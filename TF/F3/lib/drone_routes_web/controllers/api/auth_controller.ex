defmodule DroneRoutesWeb.Api.AuthController do
  @moduledoc """
  Thin REST controller coordinating user registration, login, and current-user
  inspection through `DroneRoutes.Accounts`.
  """

  use DroneRoutesWeb, :controller

  alias DroneRoutes.Accounts

  action_fallback DroneRoutesWeb.Api.FallbackController

  @doc """
  Registers a new user and returns a signed JWT access token.
  """
  @spec register(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def register(conn, params) do
    attrs = extract_credentials(params)

    with {:ok, user} <- Accounts.register_user(attrs),
         {:ok, token} <- Accounts.issue_token(user) do
      conn
      |> put_status(:created)
      |> render(:auth, user: user, token: token)
    end
  end

  @doc """
  Authenticates an existing user by name and password, returning a signed JWT.
  """
  @spec login(Plug.Conn.t(), map()) :: Plug.Conn.t() | {:error, term()}
  def login(conn, params) do
    %{"name" => name, "password" => password} = extract_credentials(params)

    with {:ok, user} <- Accounts.authenticate_user(name, password),
         {:ok, token} <- Accounts.issue_token(user) do
      render(conn, :auth, user: user, token: token)
    end
  end

  @doc """
  Returns the authenticated user identified by the Bearer JWT token.
  """
  @spec me(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def me(conn, _params) do
    render(conn, :me, user: conn.assigns.current_user)
  end

  defp extract_credentials(params) do
    %{
      "name" => Map.get(params, "name") || Map.get(params, "nome"),
      "password" => Map.get(params, "password") || Map.get(params, "senha")
    }
  end
end
