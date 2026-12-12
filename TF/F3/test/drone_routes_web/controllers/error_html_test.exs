defmodule DroneRoutesWeb.ErrorHTMLTest do
  use DroneRoutesWeb.ConnCase, async: true

  import Phoenix.Template, only: [render_to_string: 4]

  test "renders 404.html" do
    assert render_to_string(DroneRoutesWeb.ErrorHTML, "404", "html", []) ==
             "Página não encontrada"
  end

  test "renders 500.html" do
    assert render_to_string(DroneRoutesWeb.ErrorHTML, "500", "html", []) ==
             "Erro interno no servidor"
  end
end
