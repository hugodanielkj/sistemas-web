defmodule DroneRoutes.Repo.Migrations.CreateIrrigationPoints do
  use Ecto.Migration

  def change do
    create table(:irrigation_points) do
      add :position, :integer, null: false
      add :x, :float, null: false
      add :y, :float, null: false
      add :map_id, references(:maps, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:irrigation_points, [:map_id])

    create unique_index(:irrigation_points, [:map_id, :x, :y],
             name: :irrigation_points_unique_coord_per_map
           )

    create unique_index(:irrigation_points, [:map_id, :position],
             name: :irrigation_points_unique_position_per_map
           )
  end
end
