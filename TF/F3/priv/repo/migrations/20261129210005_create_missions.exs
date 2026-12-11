defmodule DroneRoutes.Repo.Migrations.CreateMissions do
  use Ecto.Migration

  def change do
    create table(:missions) do
      add :active, :boolean, null: false, default: true
      add :consumo_total, :float, null: false
      add :distancia_total, :float, null: false, default: 0.0
      add :tempo_total, :float, null: false, default: 0.0
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :drone_id, references(:drones, on_delete: :delete_all), null: false
      add :map_id, references(:maps, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:missions, [:user_id])
    create index(:missions, [:drone_id])
    create index(:missions, [:map_id])
    create unique_index(:missions, [:drone_id, :map_id], name: :missions_unique_drone_map_pair)
  end
end
