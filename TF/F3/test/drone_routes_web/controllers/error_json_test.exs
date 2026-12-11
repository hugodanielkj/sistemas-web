defmodule DroneRoutesWeb.ErrorJSONTest do
  use DroneRoutesWeb.ConnCase, async: true

  test "renders 404" do
    assert DroneRoutesWeb.ErrorJSON.render("404.json", %{}) == %{
             error: "Endpoint não encontrado.",
             errors: %{detail: "Not Found"}
           }
  end

  test "renders 500" do
    assert DroneRoutesWeb.ErrorJSON.render("500.json", %{}) == %{
             error: "Erro interno no servidor.",
             errors: %{detail: "Internal Server Error"}
           }
  end
end
