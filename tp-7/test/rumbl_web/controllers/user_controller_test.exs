defmodule RumblWeb.UserControllerTest do
  use RumblWeb.ConnCase

  alias Rumbl.Accounts

  defp create_user(_) do
    {:ok, user} = Accounts.create_user(%{name: "José", username: "josevalim"})
    %{user: user}
  end

  describe "index e show" do
    setup [:create_user]

    test "GET /users lista os usuários com View, Edit e Delete", %{conn: conn} do
      body = conn |> get(~p"/users") |> html_response(200)
      assert body =~ "Listing Users"
      assert body =~ "José"
      assert body =~ "Edit"
      assert body =~ "Delete"
    end

    test "GET /users/:id mostra um usuário", %{conn: conn, user: user} do
      body = conn |> get(~p"/users/#{user}") |> html_response(200)
      assert body =~ "Showing User"
      assert body =~ "josevalim"
    end

    test "GET /users/:id retorna 404 quando não existe", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, ~p"/users/999999") end
    end
  end

  describe "new e create" do
    test "GET /users/new renderiza o formulário", %{conn: conn} do
      assert conn |> get(~p"/users/new") |> html_response(200) =~ "New User"
    end

    test "POST /users com dados válidos redireciona com flash", %{conn: conn} do
      conn = post(conn, ~p"/users", user: %{name: "Jackie", username: "jackie"})
      assert redirected_to(conn) == ~p"/users"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Jackie created!"
    end

    test "POST /users com username 'jose valim' mostra erro de formato", %{conn: conn} do
      conn = post(conn, ~p"/users", user: %{name: "José", username: "jose valim"})
      body = html_response(conn, 200)
      assert body =~ "Oops, something went wrong!"
      assert body =~ "must contain only letters, numbers and underscores"
    end
  end

  describe "edit, update e delete" do
    setup [:create_user]

    test "GET /users/:id/edit renderiza o formulário preenchido", %{conn: conn, user: user} do
      body = conn |> get(~p"/users/#{user}/edit") |> html_response(200)
      assert body =~ "Edit User"
      assert body =~ "josevalim"
      assert body =~ ~s(name="_method" type="hidden" hidden value="put") or body =~ "_method"
    end

    test "PUT /users/:id com dados válidos atualiza no banco", %{conn: conn, user: user} do
      conn = put(conn, ~p"/users/#{user}", user: %{name: "José Valim"})
      assert redirected_to(conn) == ~p"/users/#{user}"
      assert Accounts.get_user!(user.id).name == "José Valim"
    end

    test "PUT /users/:id com dados inválidos re-renderiza com erros", %{conn: conn, user: user} do
      conn = put(conn, ~p"/users/#{user}", user: %{username: "jose valim"})
      assert html_response(conn, 200) =~ "must contain only letters, numbers and underscores"
      assert Accounts.get_user!(user.id).username == "josevalim"
    end

    test "DELETE /users/:id remove do banco", %{conn: conn, user: user} do
      conn = delete(conn, ~p"/users/#{user}")
      assert redirected_to(conn) == ~p"/users"
      assert is_nil(Accounts.get_user(user.id))
    end
  end
end
