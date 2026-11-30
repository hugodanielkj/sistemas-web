defmodule RumblWeb.UserControllerTest do
  use RumblWeb.ConnCase

  test "GET /users lists all users", %{conn: conn} do
    conn = get(conn, ~p"/users")
    body = html_response(conn, 200)
    assert body =~ "Listing Users"
    assert body =~ "José"
    assert body =~ "Bruce"
    assert body =~ "Chris"
  end

  test "GET /users/:id shows a single user", %{conn: conn} do
    conn = get(conn, ~p"/users/1")
    body = html_response(conn, 200)
    assert body =~ "Showing User"
    assert body =~ "José"
  end

  test "GET /users/:id returns 404 when not found", %{conn: conn} do
    conn = get(conn, ~p"/users/999")
    assert html_response(conn, 404)
  end
end
