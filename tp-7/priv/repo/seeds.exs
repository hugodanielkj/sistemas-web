# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     Rumbl.Repo.insert!(%Rumbl.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

alias Rumbl.Accounts
alias Rumbl.Accounts.User
alias Rumbl.Repo

for attrs <- [
      %{name: "José", username: "josevalim", password: "temppass"},
      %{name: "Bruce", username: "redrapids", password: "temppass"},
      %{name: "Chris", username: "chrismccord", password: "temppass"}
    ] do
  case Accounts.get_user_by(username: attrs.username) do
    nil ->
      {:ok, _user} = Accounts.register_user(attrs)

    %User{password_hash: nil} = user ->
      user
      |> User.registration_changeset(%{password: attrs.password})
      |> Repo.update!()

    %User{} ->
      :ok
  end
end

# Garante que quaisquer usuários legados sem hash recebam a senha temporária (Slide 20)
for %User{password_hash: nil} = user <- Repo.all(User) do
  user
  |> User.registration_changeset(%{password: "temppass"})
  |> Repo.update!()
end
