defmodule Rumbl.AccountsTest do
  use Rumbl.DataCase, async: true

  alias Rumbl.Accounts
  alias Rumbl.Accounts.User

  @valid_attrs %{name: "José", username: "josevalim"}

  defp user_fixture(attrs \\ %{}) do
    {:ok, user} = attrs |> Enum.into(@valid_attrs) |> Accounts.create_user()
    user
  end

  describe "listagem e busca" do
    test "list_users/0 retorna os usuários do banco" do
      user = user_fixture()
      assert [%User{id: id}] = Accounts.list_users()
      assert id == user.id
    end

    test "get_user/1 e get_user_by/1" do
      user = user_fixture()
      assert %User{username: "josevalim"} = Accounts.get_user(user.id)
      assert %User{name: "José"} = Accounts.get_user_by(username: "josevalim")
      assert is_nil(Accounts.get_user_by(username: "unknown"))
    end
  end

  describe "validações do changeset" do
    test "create_user/1 com dados válidos insere no banco" do
      assert {:ok, %User{id: id}} = Accounts.create_user(@valid_attrs)
      assert is_integer(id)
    end

    test "name e username são obrigatórios" do
      assert {:error, changeset} = Accounts.create_user(%{})
      assert %{name: ["can't be blank"], username: ["can't be blank"]} = errors_on(changeset)
    end

    test "username com mais de 20 caracteres é inválido" do
      changeset = Accounts.change_user(%User{}, %{name: "A", username: String.duplicate("a", 21)})
      refute changeset.valid?
    end

    test "username com caracteres especiais é inválido (Parte 1)" do
      changeset = Accounts.change_user(%User{}, %{name: "Test", username: "user@invalid!"})
      refute changeset.valid?
      assert "must contain only letters, numbers and underscores" in errors_on(changeset).username

      changeset = Accounts.change_user(%User{}, %{name: "José", username: "jose valim"})
      refute changeset.valid?
    end

    test "username com letras, números e underline é válido" do
      assert Accounts.change_user(%User{}, %{name: "Test", username: "jose_valim_42"}).valid?
    end

    test "username duplicado retorna erro em vez de exceção" do
      user_fixture()
      assert {:error, changeset} = Accounts.create_user(@valid_attrs)
      assert "has already been taken" in errors_on(changeset).username
    end
  end

  describe "edição e remoção (Parte 3)" do
    test "update_user/2 altera o registro no banco" do
      user = user_fixture()
      assert {:ok, %User{name: "José Valim"}} = Accounts.update_user(user, %{name: "José Valim"})
      assert Accounts.get_user!(user.id).name == "José Valim"
    end

    test "update_user/2 com dados inválidos não altera o banco" do
      user = user_fixture()
      assert {:error, %Ecto.Changeset{}} = Accounts.update_user(user, %{username: "jose valim"})
      assert Accounts.get_user!(user.id).username == "josevalim"
    end

    test "delete_user/1 remove o registro do banco" do
      user = user_fixture()
      assert {:ok, %User{}} = Accounts.delete_user(user)
      assert is_nil(Accounts.get_user(user.id))
    end
  end

  describe "registro e autenticação (Unidade 4.4)" do
    test "registration_changeset/2 rejeita senha com menos de 6 caracteres" do
      changeset =
        User.registration_changeset(%User{}, %{
          name: "Max",
          username: "max",
          password: "123"
        })

      refute changeset.valid?
      assert "should be at least 6 character(s)" in errors_on(changeset).password
    end

    test "register_user/1 salva password_hash com Pbkdf2 e autentica corretamente" do
      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 name: "Max",
                 username: "max",
                 password: "asecret"
               })

      assert is_binary(user.password_hash)
      assert user.password_hash != "asecret"
      assert Pbkdf2.verify_pass("asecret", user.password_hash)

      assert {:ok, %User{id: id}} = Accounts.authenticate_by_username_and_pass("max", "asecret")
      assert id == user.id

      assert {:error, :unauthorized} = Accounts.authenticate_by_username_and_pass("max", "wrong")

      assert {:error, :not_found} =
               Accounts.authenticate_by_username_and_pass("nobody", "asecret")
    end
  end
end
