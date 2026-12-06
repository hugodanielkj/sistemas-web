defmodule DroneRoutes.Accounts.Token do
  @moduledoc """
  JWT generation and verification module powered by `Joken`.

  Issues HS256 tokens carrying the authenticated user identifier (`sub`) and
  expiration claim (`exp`).
  """

  use Joken.Config

  alias DroneRoutes.Accounts.User

  @token_ttl_seconds 86_400

  @impl true
  def token_config do
    default_claims(
      iss: "drone_routes",
      aud: "drone_routes_client",
      default_exp: @token_ttl_seconds
    )
  end

  @doc """
  Generates a signed JWT access token for the given user.
  """
  @spec generate_for_user(User.t()) :: {:ok, String.t()} | {:error, term()}
  def generate_for_user(%User{id: id, name: name}) do
    claims = %{"sub" => to_string(id), "name" => name}

    case generate_and_sign(claims, signer()) do
      {:ok, token, _claims} -> {:ok, token}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Verifies a JWT signature and claims, returning the decoded claims map.
  """
  @spec verify_token(String.t()) :: {:ok, map()} | {:error, :unauthorized}
  def verify_token(token) when is_binary(token) do
    case verify_and_validate(token, signer()) do
      {:ok, claims} -> {:ok, claims}
      {:error, _reason} -> {:error, :unauthorized}
    end
  end

  def verify_token(_invalid), do: {:error, :unauthorized}

  defp signer do
    secret = Application.fetch_env!(:drone_routes, :jwt_secret)
    Joken.Signer.create("HS256", secret)
  end
end
