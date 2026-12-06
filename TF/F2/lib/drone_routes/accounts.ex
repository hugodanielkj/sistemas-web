defmodule DroneRoutes.Accounts do
  @moduledoc """
  The Accounts context.

  Encapsulates user registration, password verification, user lookup, and
  JWT authentication logic, isolating domain rules from controllers.
  """

  alias DroneRoutes.Accounts.{Token, User}
  alias DroneRoutes.Repo

  @doc """
  Registers a new user with hashed password.
  """
  @spec register_user(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def register_user(attrs) when is_map(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Authenticates a user by name and plaintext password.

  Always executes a constant-time fallback verification when the user is absent
  to mitigate timing attacks.
  """
  @spec authenticate_user(String.t(), String.t()) ::
          {:ok, User.t()} | {:error, :invalid_credentials}
  def authenticate_user(name, password) when is_binary(name) and is_binary(password) do
    trimmed_name = String.trim(name)

    case Repo.get_by(User, name: trimmed_name) do
      %User{} = user ->
        if Pbkdf2.verify_pass(password, user.password_hash) do
          {:ok, user}
        else
          {:error, :invalid_credentials}
        end

      nil ->
        Pbkdf2.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  def authenticate_user(_name, _password), do: {:error, :invalid_credentials}

  @doc """
  Issues a signed JWT access token for an authenticated user.
  """
  @spec issue_token(User.t()) :: {:ok, String.t()} | {:error, term()}
  def issue_token(%User{} = user), do: Token.generate_for_user(user)

  @doc """
  Verifies a JWT token and resolves the corresponding user from the database.
  """
  @spec get_user_from_token(String.t()) :: {:ok, User.t()} | {:error, :unauthorized}
  def get_user_from_token(token) when is_binary(token) do
    with {:ok, %{"sub" => sub}} <- Token.verify_token(token),
         {:ok, user_id} <- parse_user_id(sub),
         {:ok, user} <- fetch_user(user_id) do
      {:ok, user}
    end
  end

  def get_user_from_token(_token), do: {:error, :unauthorized}

  @doc """
  Gets a user by primary key, returning `nil` if not found.
  """
  @spec get_user(integer()) :: User.t() | nil
  def get_user(id), do: Repo.get(User, id)

  defp parse_user_id(sub) when is_binary(sub) do
    case Integer.parse(sub) do
      {id, ""} when id > 0 -> {:ok, id}
      _ -> {:error, :unauthorized}
    end
  end

  defp parse_user_id(_sub), do: {:error, :unauthorized}

  defp fetch_user(user_id) do
    case Repo.get(User, user_id) do
      %User{} = user -> {:ok, user}
      nil -> {:error, :unauthorized}
    end
  end
end
