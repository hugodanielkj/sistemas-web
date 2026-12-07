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

for attrs <- [
      %{name: "José", username: "josevalim"},
      %{name: "Bruce", username: "redrapids"},
      %{name: "Chris", username: "chrismccord"}
    ] do
  unless Accounts.get_user_by(username: attrs.username) do
    {:ok, _user} = Accounts.create_user(attrs)
  end
end
