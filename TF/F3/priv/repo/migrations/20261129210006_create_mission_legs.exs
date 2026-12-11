defmodule DroneRoutes.Repo.Migrations.CreateMissionLegs do
  use Ecto.Migration

  def change do
    create table(:mission_legs) do
      add :leg_order, :integer, null: false
      add :point_indices, {:array, :integer}, null: false
      add :consumo, :float, null: false
      add :distancia, :float, null: false
      add :tempo, :float, null: false
      add :mission_id, references(:missions, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:mission_legs, [:mission_id])

    create unique_index(:mission_legs, [:mission_id, :leg_order],
             name: :mission_legs_unique_order_per_mission
           )
  end
end
