defmodule Rumbl.AccountsTest do
  use ExUnit.Case, async: true

  alias Rumbl.Accounts
  alias Rumbl.Accounts.User

  test "list_users/0 returns static users" do
    users = Accounts.list_users()
    assert length(users) == 3
    assert Enum.all?(users, &match?(%User{}, &1))
  end

  test "get_user/1 finds user by id" do
    assert %User{id: "1", name: "José", username: "josevalim"} = Accounts.get_user("1")
    assert is_nil(Accounts.get_user("999"))
  end

  test "get_user_by/1 finds user by attributes" do
    assert %User{id: "2", name: "Bruce", username: "redrapids"} =
             Accounts.get_user_by(%{username: "redrapids"})

    assert %User{id: "2", name: "Bruce"} = Accounts.get_user_by(name: "Bruce")
    assert is_nil(Accounts.get_user_by(%{username: "unknown"}))
  end
end
