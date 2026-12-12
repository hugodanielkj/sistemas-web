defmodule RumblWeb.SessionControllerTest do
  use RumblWeb.ConnCase

  alias Rumbl.Accounts

  defp register_user(_) do
    {:ok, user} =
      Accounts.register_user(%{name: "José", username: "josevalim", password: "temppass"})

    %{user: user}
  end

  describe "GET /sessions/new" do
    test "renderiza o formulário de login com links de visitante no cabeçalho", %{conn: conn} do
      body = conn |> get(~p"/sessions/new") |> html_response(200)
      assert body =~ "Login"
      assert body =~ "Register"
      assert body =~ "Log in"
    end
  end

  describe "POST /sessions e DELETE /sessions/:id" do
    setup [:register_user]

    test "POST /sessions com credenciais válidas autentica e redireciona para /", %{
      conn: conn,
      user: user
    } do
      conn =
        post(conn, ~p"/sessions", session: %{username: "josevalim", password: "temppass"})

      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Welcome back!"
      assert get_session(conn, :user_id) == user.id

      home_body = conn |> recycle() |> get(~p"/") |> html_response(200)
      assert home_body =~ "josevalim"
      assert home_body =~ "Log out"
    end

    test "POST /sessions com senha inválida exibe erro e re-renderiza login", %{conn: conn} do
      conn =
        post(conn, ~p"/sessions", session: %{username: "josevalim", password: "wrongpass"})

      body = html_response(conn, 200)
      assert body =~ "Login"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "Invalid username/password combination"

      assert is_nil(get_session(conn, :user_id))
    end

    test "POST /sessions com usuário inexistente exibe erro", %{conn: conn} do
      conn =
        post(conn, ~p"/sessions", session: %{username: "unknown", password: "temppass"})

      assert html_response(conn, 200) =~ "Login"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "Invalid username/password combination"
    end

    test "DELETE /sessions/:id encerra a sessão e redireciona para /", %{
      conn: conn,
      user: user
    } do
      conn =
        conn
        |> init_test_session(user_id: user.id)
        |> delete(~p"/sessions/#{user}")

      assert redirected_to(conn) == ~p"/"
      assert conn.private.plug_session_info == :drop

      home_body = conn |> recycle() |> get(~p"/") |> html_response(200)
      assert home_body =~ "Register"
      assert home_body =~ "Log in"
    end
  end
end
