defmodule DroneRoutesWeb.PageControllerTest do
  use DroneRoutesWeb.ConnCase

  test "GET / renders login and registration screen", %{conn: conn} do
    conn = get(conn, ~p"/")
    body = html_response(conn, 200)
    assert body =~ "Sistema de Otimização de Rotas para Drones de Irrigação"
    assert body =~ "form-login"
    assert body =~ "form-cadastro"
  end

  test "GET /drones renders drones management screen", %{conn: conn} do
    conn = get(conn, ~p"/drones")
    assert html_response(conn, 200) =~ "Meus drones"
  end

  test "GET /mapas renders maps management screen", %{conn: conn} do
    conn = get(conn, ~p"/mapas")
    assert html_response(conn, 200) =~ "Meus mapas"
  end

  test "GET /missoes renders missions screen", %{conn: conn} do
    conn = get(conn, ~p"/missoes")
    assert html_response(conn, 200) =~ "Minhas missões"
  end

  test "GET /missoes/:id renders mission detail screen", %{conn: conn} do
    conn = get(conn, ~p"/missoes/42")
    body = html_response(conn, 200)
    assert body =~ "Detalhe da missão"
    assert body =~ ~s(data-mission-id="42")
  end
end
