defmodule DroneRoutesWeb.ErrorJSON do
  @moduledoc """
  JSON error renderer invoked by the endpoint for uncaught HTTP errors on JSON
  requests (e.g. 404, 500).
  """

  @doc """
  Renders standard HTTP error responses in JSON format.
  """
  @spec render(String.t(), map()) :: map()
  def render("404.json", _assigns) do
    %{error: "Endpoint não encontrado.", errors: %{detail: "Not Found"}}
  end

  def render("500.json", _assigns) do
    %{error: "Erro interno no servidor.", errors: %{detail: "Internal Server Error"}}
  end

  def render(template, _assigns) do
    detail = Phoenix.Controller.status_message_from_template(template)
    %{error: detail, errors: %{detail: detail}}
  end
end
