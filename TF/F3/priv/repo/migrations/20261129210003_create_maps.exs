defmodule DroneRoutes.Repo.Migrations.CreateMaps do
  use Ecto.Migration

  def change do
    create table(:maps) do
      add :nome, :string, null: false
      add :carga_x, :float, null: false
      add :carga_y, :float, null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:maps, [:user_id])
  end
end
