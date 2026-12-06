defmodule DroneRoutesWeb.Api.FallbackController do
  @moduledoc """
  Centralized fallback controller translating domain error tuples returned by
  Contexts into consistent HTTP status codes and JSON error payloads.
  """

  use DroneRoutesWeb, :controller

  alias DroneRoutesWeb.Api.ChangesetJSON

  @doc """
  Handles `{:error, reason}` tuples returned from API controller actions.
  """
  @spec call(Plug.Conn.t(), {:error, term()}) :: Plug.Conn.t()
  def call(conn, {:error, %Ecto.Changeset{} = changeset}) do
    conn
    |> put_status(:unprocessable_entity)
    |> put_view(json: ChangesetJSON)
    |> render(:error, changeset: changeset)
  end

  def call(conn, {:error, :invalid_credentials}) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "Nome de usuário ou senha inválidos."})
  end

  def call(conn, {:error, :unauthorized}) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "Não autenticado."})
  end

  def call(conn, {:error, :not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "Recurso não encontrado."})
  end

  def call(conn, {:error, :drone_not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "Drone não encontrado para o usuário autenticado."})
  end

  def call(conn, {:error, :map_not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "Mapa não encontrado para o usuário autenticado."})
  end

  def call(conn, {:error, {:infeasible_route, details}}) do
    message =
      "Rota inviável: o ponto #{details.point_number} exige #{details.required_energy} mAh " <>
        "(ida e volta), acima da bateria do drone (#{details.battery_capacity} mAh)."

    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: message, details: details})
  end

  def call(conn, {:error, :bad_request}) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "Parâmetros obrigatórios ausentes ou malformados."})
  end
end
