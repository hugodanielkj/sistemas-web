defmodule DroneRoutes.Missions.RouteOptimizerTest do
  use ExUnit.Case, async: true

  alias DroneRoutes.Fleet.Drone
  alias DroneRoutes.Maps.IrrigationPoint
  alias DroneRoutes.Maps.Map, as: OperationMap
  alias DroneRoutes.Missions.RouteOptimizer

  defp build_map(carga_x, carga_y, coords) do
    points =
      coords
      |> Enum.with_index()
      |> Enum.map(fn {{x, y}, idx} -> %IrrigationPoint{position: idx, x: x * 1.0, y: y * 1.0} end)

    %OperationMap{
      nome: "Mapa Teste",
      carga_x: carga_x * 1.0,
      carga_y: carga_y * 1.0,
      irrigation_points: points
    }
  end

  defp build_drone(consumo, velocidade, bateria) do
    %Drone{
      nome: "Drone Teste",
      consumo: consumo * 1.0,
      velocidade: velocidade * 1.0,
      bateria: bateria * 1.0
    }
  end

  describe "exact optimizer (N <= 10)" do
    test "computes deterministic optimal single leg when battery suffices" do
      drone = build_drone(5, 10, 200)
      map = build_map(0, 0, [{10, 20}, {30, 15}, {40, 40}, {15, 45}])

      assert {:ok, result1} = RouteOptimizer.optimize(drone, map)
      assert {:ok, result2} = RouteOptimizer.optimize(drone, map)
      assert result1 == result2

      assert length(result1.legs) == 1
      assert Enum.all?(result1.legs, &(&1.consumo <= drone.bateria))

      visited = result1.legs |> Enum.flat_map(& &1.point_indices) |> Enum.sort()
      assert visited == [0, 1, 2, 3]
    end

    test "splits into multiple feasible legs under tighter battery capacity" do
      drone = build_drone(5, 10, 80)
      map = build_map(0, 0, [{10, 20}, {30, 15}, {40, 40}, {15, 45}])

      assert {:ok, result} = RouteOptimizer.optimize(drone, map)
      assert length(result.legs) >= 2
      assert Enum.all?(result.legs, &(&1.consumo <= drone.bateria + 1.0e-6))

      visited = result.legs |> Enum.flat_map(& &1.point_indices) |> Enum.sort()
      assert visited == [0, 1, 2, 3]
    end

    test "accounts for remaining payload weight when choosing leg direction" do
      drone = build_drone(2, 10, 200)
      charging = {0.0, 0.0}
      points = {{5.0, 0.0}, {40.0, 0.0}}

      leg_near_first = RouteOptimizer.evaluate_leg([0, 1], charging, points, drone)
      leg_far_first = RouteOptimizer.evaluate_leg([1, 0], charging, points, drone)

      assert leg_near_first.consumo < leg_far_first.consumo

      map = build_map(0, 0, [{5, 0}, {40, 0}])
      assert {:ok, result} = RouteOptimizer.optimize(drone, map)
      assert [%{point_indices: [0, 1]}] = result.legs
    end

    test "returns infeasible_route error when a single point exceeds battery" do
      drone = build_drone(10, 10, 30)
      map = build_map(0, 0, [{5, 0}, {100, 100}])

      assert {:error, {:infeasible_route, details}} = RouteOptimizer.optimize(drone, map)
      assert details.point_index == 1
      assert details.point_number == 2
      assert details.required_energy > drone.bateria
    end
  end

  describe "scalable deterministic optimizer (N > 10)" do
    test "covers all points deterministically within battery limits for 35 points" do
      drone = build_drone(4, 12, 140)

      coords =
        for row <- 1..5, col <- 1..7 do
          {col * 12, row * 10}
        end

      map = build_map(0, 0, coords)

      assert {:ok, r1} = RouteOptimizer.optimize(drone, map)
      assert {:ok, r2} = RouteOptimizer.optimize(drone, map)
      assert r1 == r2

      visited = r1.legs |> Enum.flat_map(& &1.point_indices) |> Enum.sort()
      assert visited == Enum.to_list(0..34)
      assert Enum.all?(r1.legs, &(&1.consumo <= drone.bateria + 1.0e-6))
      assert r1.consumo_total > 0
      assert r1.distancia_total > 0
      assert r1.tempo_total > 0
    end
  end
end
