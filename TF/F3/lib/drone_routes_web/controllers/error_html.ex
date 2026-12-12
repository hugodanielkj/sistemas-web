defmodule DroneRoutesWeb.ErrorHTML do
  @moduledoc """
  HTML error renderer invoked by the endpoint for uncaught HTTP errors on
  browser requests.
  """

  use DroneRoutesWeb, :html

  @doc """
  Renders localized status messages for browser HTTP error responses.
  """
  @spec render(String.t(), map()) :: String.t()
  def render("404.html", _assigns), do: "Página não encontrada"
  def render("500.html", _assigns), do: "Erro interno no servidor"

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
