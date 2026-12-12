defmodule DroneRoutesWeb.Api.ApiIntegrationTest do
  use DroneRoutesWeb.ConnCase, async: true

  alias DroneRoutes.Accounts.User
  alias DroneRoutes.Repo

  defp register_and_auth(conn, name, password \\ "senha123") do
    resp =
      conn
      |> post("/api/auth/register", %{name: name, password: password})
      |> json_response(201)

    token = resp["token"]
    user = resp["user"]

    authed_conn =
      build_conn()
      |> put_req_header("accept", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {authed_conn, user, token}
  end

  describe "authentication and authorization" do
    test "registers user with hashed password only and issues JWT", %{conn: conn} do
      resp =
        conn
        |> post("/api/auth/register", %{name: "agricultor", password: "segredo123"})
        |> json_response(201)

      assert is_binary(resp["token"])
      assert resp["user"]["name"] == "agricultor"

      db_user = Repo.get!(User, resp["user"]["id"])
      assert is_binary(db_user.password_hash)
      refute db_user.password_hash == "segredo123"
      assert Pbkdf2.verify_pass("segredo123", db_user.password_hash)
    end

    test "rejects duplicate username and weak passwords", %{conn: conn} do
      assert %{"error" => _} =
               conn
               |> post("/api/auth/register", %{name: "a", password: "123"})
               |> json_response(422)

      _ = post(conn, "/api/auth/register", %{name: "unico", password: "password123"})

      assert %{"errors" => %{"name" => _}} =
               build_conn()
               |> post("/api/auth/register", %{name: "unico", password: "password123"})
               |> json_response(422)
    end

    test "logs in with valid credentials and rejects invalid credentials", %{conn: conn} do
      _ = post(conn, "/api/auth/register", %{name: "carlos", password: "password123"})

      login_resp =
        build_conn()
        |> post("/api/auth/login", %{name: "carlos", password: "password123"})
        |> json_response(200)

      assert is_binary(login_resp["token"])
      assert login_resp["user"]["name"] == "carlos"

      assert %{"error" => _} =
               build_conn()
               |> post("/api/auth/login", %{name: "carlos", password: "errada"})
               |> json_response(401)
    end

    test "blocks unauthenticated access to protected routes", %{conn: conn} do
      assert %{"error" => _} = conn |> get("/api/drones") |> json_response(401)

      assert %{"error" => _} =
               build_conn()
               |> put_req_header("authorization", "Bearer token-invalido")
               |> get("/api/drones")
               |> json_response(401)
    end

    test "responds to CORS preflight OPTIONS requests", %{conn: conn} do
      resp_conn = options(conn, "/api/drones")
      assert resp_conn.status == 204
      assert get_resp_header(resp_conn, "access-control-allow-origin") == ["*"]
    end
  end

  describe "drones CRUD, validation, and user isolation" do
    test "creates, lists, updates, deletes drones and validates positive fields", %{conn: conn} do
      {authed_a, _user_a, _} = register_and_auth(conn, "produtor_a")
      {authed_b, _user_b, _} = register_and_auth(build_conn(), "produtor_b")

      assert %{"errors" => errors} =
               authed_a
               |> post("/api/drones", %{nome: "Inválido", consumo: 0, velocidade: -5, bateria: 0})
               |> json_response(422)

      assert Map.has_key?(errors, "consumo")
      assert Map.has_key?(errors, "velocidade")
      assert Map.has_key?(errors, "bateria")

      created =
        authed_a
        |> post("/api/drones", %{nome: "Drone Alfa", consumo: 5, velocidade: 10, bateria: 200})
        |> json_response(201)

      drone_id = created["drone"]["id"]
      assert created["drone"]["nome"] == "Drone Alfa"

      list_a = authed_a |> get("/api/drones") |> json_response(200)
      assert length(list_a["drones"]) == 1

      list_b = authed_b |> get("/api/drones") |> json_response(200)
      assert list_b["drones"] == []

      assert %{"error" => _} = authed_b |> get("/api/drones/#{drone_id}") |> json_response(404)

      updated =
        authed_a
        |> put("/api/drones/#{drone_id}", %{
          nome: "Drone Alfa v2",
          consumo: 6,
          velocidade: 12,
          bateria: 250
        })
        |> json_response(200)

      assert updated["drone"]["nome"] == "Drone Alfa v2"

      del_conn = delete(authed_a, "/api/drones/#{drone_id}")
      assert del_conn.status == 204
    end
  end

  describe "maps CRUD and coordinate uniqueness" do
    test "enforces 1..1000 points and rejects duplicate coordinates", %{conn: conn} do
      {authed, _user, _} = register_and_auth(conn, "map_owner")

      assert %{"errors" => _} =
               authed
               |> post("/api/maps", %{nome: "Vazio", carga: %{x: 0, y: 0}, pontos: []})
               |> json_response(422)

      assert %{"errors" => %{"pontos" => _}} =
               authed
               |> post("/api/maps", %{
                 nome: "Coincide Carga",
                 carga: %{x: 0, y: 0},
                 pontos: [%{x: 0, y: 0}]
               })
               |> json_response(422)

      assert %{"errors" => %{"pontos" => _}} =
               authed
               |> post("/api/maps", %{
                 nome: "Ponto Repetido",
                 carga: %{x: 0, y: 0},
                 pontos: [%{x: 10, y: 10}, %{x: 10, y: 10}]
               })
               |> json_response(422)

      created =
        authed
        |> post("/api/maps", %{
          nome: "Fazenda Norte",
          carga: %{x: 0, y: 0},
          pontos: [%{x: 10, y: 20}, %{x: 30, y: 15}]
        })
        |> json_response(201)

      map_id = created["map"]["id"]
      assert length(created["map"]["pontos"]) == 2

      updated =
        authed
        |> put("/api/maps/#{map_id}", %{
          nome: "Fazenda Norte Expandida",
          carga: %{x: 1, y: 1},
          pontos: [%{x: 10, y: 20}, %{x: 30, y: 15}, %{x: 20, y: 35}]
        })
        |> json_response(200)

      assert updated["map"]["nome"] == "Fazenda Norte Expandida"
      assert length(updated["map"]["pontos"]) == 3
    end
  end

  describe "mission calculation, caching, deactivation, and recalculation" do
    test "calculates, reuses repeated pair, deactivates on edit, and recalculates", %{conn: conn} do
      {authed, _user, _} = register_and_auth(conn, "mission_operator")

      drone =
        authed
        |> post("/api/drones", %{nome: "Drone X", consumo: 5, velocidade: 10, bateria: 200})
        |> json_response(201)
        |> Map.fetch!("drone")

      map =
        authed
        |> post("/api/maps", %{
          nome: "Talhão 1",
          carga: %{x: 0, y: 0},
          pontos: [%{x: 10, y: 20}, %{x: 30, y: 15}, %{x: 40, y: 40}, %{x: 15, y: 45}]
        })
        |> json_response(201)
        |> Map.fetch!("map")

      first =
        authed
        |> post("/api/missions", %{drone_id: drone["id"], map_id: map["id"]})
        |> json_response(201)

      assert first["status"] == "created"
      mission_id = first["mission"]["id"]
      initial_energy = first["mission"]["consumo_total"]
      assert length(first["mission"]["pernas"]) >= 1

      reused =
        authed
        |> post("/api/missions", %{drone_id: drone["id"], map_id: map["id"]})
        |> json_response(200)

      assert reused["status"] == "reused"
      assert reused["mission"]["id"] == mission_id
      assert reused["mission"]["consumo_total"] == initial_energy

      detail = authed |> get("/api/missions/#{mission_id}") |> json_response(200)
      assert detail["mission"]["drone"]["nome"] == "Drone X"
      assert detail["mission"]["mapa"]["nome"] == "Talhão 1"
      assert length(detail["mission"]["pernas_detalhes"]) == length(first["mission"]["pernas"])

      _ =
        authed
        |> put("/api/drones/#{drone["id"]}", %{
          nome: "Drone X",
          consumo: 15,
          velocidade: 10,
          bateria: 200
        })
        |> json_response(200)

      listed_after_drone_edit = authed |> get("/api/missions") |> json_response(200)
      assert listed_after_drone_edit["missions"] == []
      assert %{"error" => _} = authed |> get("/api/missions/#{mission_id}") |> json_response(404)

      recalculated =
        authed
        |> post("/api/missions", %{drone_id: drone["id"], map_id: map["id"]})
        |> json_response(200)

      assert recalculated["status"] == "recalculated"
      assert recalculated["mission"]["id"] == mission_id
      assert recalculated["mission"]["consumo_total"] > initial_energy

      _ =
        authed
        |> put("/api/maps/#{map["id"]}", %{
          nome: "Talhão 1",
          carga: %{x: 0, y: 0},
          pontos: [%{x: 5, y: 5}]
        })
        |> json_response(200)

      assert %{"missions" => []} = authed |> get("/api/missions") |> json_response(200)

      recalculated_after_map =
        authed
        |> post("/api/missions", %{drone_id: drone["id"], map_id: map["id"]})
        |> json_response(200)

      assert recalculated_after_map["status"] == "recalculated"
      assert recalculated_after_map["mission"]["pernas"] == [[0]]
    end

    test "returns 422 when route exceeds drone battery capacity", %{conn: conn} do
      {authed, _user, _} = register_and_auth(conn, "tiny_battery_user")

      drone =
        authed
        |> post("/api/drones", %{nome: "Mini", consumo: 5, velocidade: 10, bateria: 20})
        |> json_response(201)
        |> Map.fetch!("drone")

      map =
        authed
        |> post("/api/maps", %{
          nome: "Distante",
          carga: %{x: 0, y: 0},
          pontos: [%{x: 500, y: 500}]
        })
        |> json_response(201)
        |> Map.fetch!("map")

      resp =
        authed
        |> post("/api/missions", %{drone_id: drone["id"], map_id: map["id"]})
        |> json_response(422)

      assert resp["error"] =~ "Rota inviável"
      assert resp["details"]["point_number"] == 1
    end
  end
end
