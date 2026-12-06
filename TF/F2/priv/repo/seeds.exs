alias DroneRoutes.{Accounts, Fleet, Maps, Missions, Repo}
alias DroneRoutes.Accounts.User

case Repo.get_by(User, name: "operador") do
  %User{} ->
    IO.puts("Dados iniciais ja existem (usuario: operador).")

  nil ->
    {:ok, user} = Accounts.register_user(%{"name" => "operador", "password" => "123456"})

    {:ok, drone_alfa} =
      Fleet.create_drone(user.id, %{
        "nome" => "Drone Alfa",
        "consumo" => 5,
        "velocidade" => 10,
        "bateria" => 200
      })

    {:ok, drone_beta} =
      Fleet.create_drone(user.id, %{
        "nome" => "Drone Beta",
        "consumo" => 8,
        "velocidade" => 15,
        "bateria" => 350
      })

    {:ok, fazenda_norte} =
      Maps.create_map(user.id, %{
        "nome" => "Fazenda Norte",
        "carga" => %{"x" => 0, "y" => 0},
        "pontos" => [
          %{"x" => 10, "y" => 20},
          %{"x" => 30, "y" => 15},
          %{"x" => 40, "y" => 40},
          %{"x" => 15, "y" => 45}
        ]
      })

    {:ok, sitio_leste} =
      Maps.create_map(user.id, %{
        "nome" => "Sítio Leste",
        "carga" => %{"x" => 5, "y" => 5},
        "pontos" => [
          %{"x" => 20, "y" => 10},
          %{"x" => 35, "y" => 30}
        ]
      })

    {:ok, _m1, :created} = Missions.calculate_mission(user.id, drone_alfa.id, fazenda_norte.id)
    {:ok, _m2, :created} = Missions.calculate_mission(user.id, drone_beta.id, sitio_leste.id)

    IO.puts("Seeds criados com sucesso! Usuario demo: operador / Senha: 123456")
end
