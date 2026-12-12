defmodule RumblWeb.UserControllerTest do
  use RumblWeb.ConnCase

  alias Rumbl.Accounts

  defp create_users(_) do
    {:ok, user} =
      Accounts.register_user(%{name: "José", username: "josevalim", password: "temppass"})

    {:ok, other_user} =
      Accounts.register_user(%{name: "Bruce", username: "redrapids", password: "temppass"})

    %{user: user, other_user: other_user}
  end

  defp log_in(conn, user) do
    init_test_session(conn, user_id: user.id)
  end

  describe "proteção de rotas para visitantes não autenticados" do
    setup [:create_users]

    test "requisições sem autenticação são redirecionadas para / com flash de erro", %{
      conn: conn,
      user: user
    } do
      Enum.each(
        [
          get(conn, ~p"/users"),
          get(conn, ~p"/users/#{user}"),
          get(conn, ~p"/users/#{user}/edit"),
          put(conn, ~p"/users/#{user}", user: %{name: "Hacked"}),
          delete(conn, ~p"/users/#{user}")
        ],
        fn conn ->
          assert redirected_to(conn) == ~p"/"

          assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
                   "You must be logged in to access that page"

          assert conn.halted
        end
      )
    end
  end

  describe "index e show (autenticado)" do
    setup [:create_users]

    test "GET /users lista os usuários com View, Edit e Delete", %{conn: conn, user: user} do
      body = conn |> log_in(user) |> get(~p"/users") |> html_response(200)
      assert body =~ "Listing Users"
      assert body =~ "José"
      assert body =~ "Edit"
      assert body =~ "Delete"
    end

    test "GET /users/:id mostra um usuário", %{conn: conn, user: user} do
      body = conn |> log_in(user) |> get(~p"/users/#{user}") |> html_response(200)
      assert body =~ "Showing User"
      assert body =~ "josevalim"
    end

    test "GET /users/:id retorna 404 quando não existe", %{conn: conn, user: user} do
      assert_error_sent 404, fn ->
        conn |> log_in(user) |> get(~p"/users/999999")
      end
    end
  end

  describe "new e create (cadastro com senha)" do
    test "GET /users/new renderiza o formulário com campo de senha", %{conn: conn} do
      body = conn |> get(~p"/users/new") |> html_response(200)
      assert body =~ "New User"
      assert body =~ ~s(type="password")
    end

    test "POST /users com dados válidos registra, autentica e redireciona com flash", %{
      conn: conn
    } do
      conn =
        post(conn, ~p"/users",
          user: %{name: "Jackie", username: "jackie", password: "secretpassword"}
        )

      assert redirected_to(conn) == ~p"/users"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Jackie created!"
      assert is_integer(get_session(conn, :user_id))
    end

    test "POST /users com username 'jose valim' ou senha curta mostra erros", %{conn: conn} do
      conn =
        post(conn, ~p"/users", user: %{name: "José", username: "jose valim", password: "123"})

      body = html_response(conn, 200)
      assert body =~ "Oops, something went wrong!"
      assert body =~ "must contain only letters, numbers and underscores"
      assert body =~ "should be at least 6 character(s)"
    end
  end

  describe "edit, update e autorização (Atividade Prática págs. 56-57)" do
    setup [:create_users]

    test "GET /users/:id/edit permite editar o próprio perfil", %{conn: conn, user: user} do
      body = conn |> log_in(user) |> get(~p"/users/#{user}/edit") |> html_response(200)
      assert body =~ "Edit User"
      assert body =~ "josevalim"
      assert body =~ "_method"
    end

    test "PUT /users/:id com dados válidos atualiza o próprio perfil no banco", %{
      conn: conn,
      user: user
    } do
      conn =
        conn
        |> log_in(user)
        |> put(~p"/users/#{user}", user: %{name: "José Valim"})

      assert redirected_to(conn) == ~p"/users/#{user}"
      assert Accounts.get_user!(user.id).name == "José Valim"
    end

    test "PUT /users/:id com dados inválidos re-renderiza com erros", %{conn: conn, user: user} do
      conn =
        conn
        |> log_in(user)
        |> put(~p"/users/#{user}", user: %{username: "jose valim"})

      assert html_response(conn, 200) =~ "must contain only letters, numbers and underscores"
      assert Accounts.get_user!(user.id).username == "josevalim"
    end

    test "GET /users/:other_id/edit bloqueia tentativa de editar outro usuário", %{
      conn: conn,
      user: user,
      other_user: other_user
    } do
      conn =
        conn
        |> log_in(user)
        |> get(~p"/users/#{other_user}/edit")

      assert redirected_to(conn) == ~p"/users"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You cannot edit other users"
      assert conn.halted
    end

    test "PUT /users/:other_id bloqueia tentativa de atualizar outro usuário", %{
      conn: conn,
      user: user,
      other_user: other_user
    } do
      conn =
        conn
        |> log_in(user)
        |> put(~p"/users/#{other_user}", user: %{name: "Alterado Indevidamente"})

      assert redirected_to(conn) == ~p"/users"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You cannot edit other users"
      assert conn.halted
      assert Accounts.get_user!(other_user.id).name == "Bruce"
    end

    test "DELETE /users/:id remove do banco quando autenticado", %{conn: conn, user: user} do
      conn =
        conn
        |> log_in(user)
        |> delete(~p"/users/#{user}")

      assert redirected_to(conn) == ~p"/users"
      assert is_nil(Accounts.get_user(user.id))
    end
  end
end
