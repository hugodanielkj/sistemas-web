defmodule DroneRoutesWeb.Api.AuthJSON do
  @moduledoc """
  JSON serialization for user authentication and session responses.
  """

  alias DroneRoutes.Accounts.User

  @doc """
  Renders an authentication payload containing the signed JWT and public user data.
  """
  @spec auth(%{user: User.t(), token: String.t()}) :: map()
  def auth(%{user: %User{} = user, token: token}) do
    %{
      token: token,
      user: user_data(user)
    }
  end

  @doc """
  Renders the currently authenticated user profile.
  """
  @spec me(%{user: User.t()}) :: map()
  def me(%{user: %User{} = user}) do
    %{user: user_data(user)}
  end

  defp user_data(%User{} = user) do
    %{
      id: user.id,
      name: user.name
    }
  end
end
