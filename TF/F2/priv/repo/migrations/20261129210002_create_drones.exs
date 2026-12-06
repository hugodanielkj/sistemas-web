defmodule DroneRoutes.Repo.Migrations.CreateDrones do
  use Ecto.Migration

  def change do
    create table(:drones) do
      add :nome, :string, null: false
      add :consumo, :float, null: false
      add :velocidade, :float, null: false
      add :bateria, :float, null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:drones, [:user_id])
    create constraint(:drones, :consumo_must_be_positive, check: "consumo > 0")
    create constraint(:drones, :velocidade_must_be_positive, check: "velocidade > 0")
    create constraint(:drones, :bateria_must_be_positive, check: "bateria > 0")
  end
end
