defmodule DroneRoutes.Missions.RouteOptimizer do
  @moduledoc """
  Deterministic energy-optimal route planner for agricultural irrigation drones.

  ## Physical Energy Model

  Each flight leg departs from the map's charging station `C = (carga_x, carga_y)`,
  visits a sequence of irrigation points `[p_1, p_2, ..., p_k]`, and returns to `C`
  without exceeding the drone's battery capacity (`drone.bateria`).

  Energy consumption accounts for:
  - Euclidean travel distance between consecutive points;
  - Drone average speed (`drone.velocidade`) via flight time (`distance / speed`)
    plus aerodynamic drag;
  - Irrigation stop consumption (`drone.consumo`) at each visited point;
  - Remaining payload weight factor `1 + 0.05 * r`, where `r` is the number of
    irrigations still pending on the current flight leg (decreasing by 1 after each
    point and equal to `0` on the return segment to the charging station).

  ## Deterministic Optimization Strategy

  - **Up to 10 points**: Exact global optimum via backwards Held-Karp Bitmask DP
    (which captures exact remaining-payload weights) followed by exact Set
    Partitioning DP.
  - **11 to 1000 points**: Deterministic Nearest-Neighbor giant tour + bounded
    2-opt refinement + exact Prins' Optimal Split DP + intra-leg energy
    refinement. Zero randomness is used, guaranteeing identical outputs for
    repeated invocations.
  """

  import Bitwise

  alias DroneRoutes.Fleet.Drone
  alias DroneRoutes.Maps.Map, as: OperationMap

  @exact_threshold 10
  @payload_weight_factor 0.05
  @drag_coefficient 0.5
  @irrigation_stop_time 1.0
  @epsilon 1.0e-9
  @max_two_opt_passes 25
  @max_intra_leg_opt_size 40

  @type coord :: {float(), float()}

  @type leg_result :: %{
          point_indices: [non_neg_integer()],
          consumo: float(),
          distancia: float(),
          tempo: float()
        }

  @type optimization_result :: %{
          legs: [leg_result()],
          consumo_total: float(),
          distancia_total: float(),
          tempo_total: float()
        }

  @doc """
  Computes the deterministic minimum-energy route splitting all irrigation points
  of `map` into feasible flight legs for `drone`.

  Returns `{:error, {:infeasible_route, details}}` if any irrigation point cannot
  be reached and returned from within `drone.bateria`.
  """
  @spec optimize(Drone.t(), OperationMap.t()) ::
          {:ok, optimization_result()} | {:error, {:infeasible_route, map()}}
  def optimize(%Drone{} = drone, %OperationMap{} = map) do
    charging = {map.carga_x * 1.0, map.carga_y * 1.0}

    points =
      map.irrigation_points
      |> Enum.sort_by(& &1.position)
      |> Enum.map(&{&1.x * 1.0, &1.y * 1.0})
      |> List.to_tuple()

    n = tuple_size(points)

    with :ok <- verify_individual_feasibility(charging, points, drone, n) do
      leg_sequences =
        if n <= @exact_threshold do
          solve_exact(charging, points, drone, n)
        else
          solve_scalable(charging, points, drone, n)
        end

      {:ok, build_final_result(leg_sequences, charging, points, drone)}
    end
  end

  @doc """
  Evaluates exact energy consumption, distance, and duration for a single leg
  visiting `indices` in order starting and ending at `charging`.
  """
  @spec evaluate_leg([non_neg_integer()], coord(), tuple(), Drone.t()) :: leg_result()
  def evaluate_leg(indices, charging, points, %Drone{} = drone) do
    initial_remaining = length(indices)

    {last_coord, energy, dist, time, _remaining} =
      Enum.reduce(indices, {charging, 0.0, 0.0, 0.0, initial_remaining}, fn idx,
                                                                            {curr, e_acc, d_acc,
                                                                             t_acc, rem} ->
        target = elem(points, idx)
        seg_dist = euclidean_distance(curr, target)
        seg_e = segment_energy(seg_dist, drone.velocidade, rem) + drone.consumo
        seg_t = seg_dist / drone.velocidade + @irrigation_stop_time
        {target, e_acc + seg_e, d_acc + seg_dist, t_acc + seg_t, rem - 1}
      end)

    return_dist = euclidean_distance(last_coord, charging)
    return_e = segment_energy(return_dist, drone.velocidade, 0)
    return_t = return_dist / drone.velocidade

    %{
      point_indices: indices,
      consumo: round_metric(energy + return_e),
      distancia: round_metric(dist + return_dist),
      tempo: round_metric(time + return_t)
    }
  end

  defp verify_individual_feasibility(_charging, _points, _drone, 0), do: :ok

  defp verify_individual_feasibility(charging, points, drone, n) do
    Enum.reduce_while(0..(n - 1), :ok, fn idx, :ok ->
      leg = evaluate_leg([idx], charging, points, drone)

      if leg.consumo <= drone.bateria + @epsilon do
        {:cont, :ok}
      else
        {:halt,
         {:error,
          {:infeasible_route,
           %{
             point_index: idx,
             point_number: idx + 1,
             required_energy: Float.round(leg.consumo, 2),
             battery_capacity: drone.bateria
           }}}}
      end
    end)
  end

  defp solve_exact(charging, points, drone, n) do
    dist_matrix = build_distance_matrix(charging, points, n)
    suffix_dp = build_suffix_dp(dist_matrix, drone, n)
    feasible_legs = build_feasible_single_legs(suffix_dp, dist_matrix, drone, n)
    partition_subsets(feasible_legs, n)
  end

  defp build_distance_matrix(charging, points, n) do
    coords = List.to_tuple([charging | Tuple.to_list(points)])

    for i <- 0..n do
      ci = elem(coords, i)

      for j <- 0..n do
        euclidean_distance(ci, elem(coords, j))
      end
      |> List.to_tuple()
    end
    |> List.to_tuple()
  end

  defp dist_from_matrix(matrix, from_idx, to_idx) do
    matrix |> elem(from_idx) |> elem(to_idx)
  end

  defp build_suffix_dp(dist_matrix, drone, n) do
    masks_by_size =
      1..((1 <<< n) - 1)
      |> Enum.group_by(&popcount/1)

    base_dp =
      Enum.reduce(0..(n - 1), %{}, fn i, acc ->
        mask = 1 <<< i
        return_dist = dist_from_matrix(dist_matrix, i + 1, 0)
        energy = drone.consumo + segment_energy(return_dist, drone.velocidade, 0)
        Map.put(acc, {mask, i}, {energy, [i]})
      end)

    if n == 1 do
      base_dp
    else
      Enum.reduce(2..n, base_dp, fn size, dp_acc ->
        masks = Map.get(masks_by_size, size, [])

        Enum.reduce(masks, dp_acc, fn mask, acc ->
          compute_suffix_entries(mask, size, dist_matrix, drone, n, acc)
        end)
      end)
    end
  end

  defp compute_suffix_entries(mask, size, dist_matrix, drone, n, dp) do
    members = mask_to_indices(mask, n)
    remaining_after_first = size - 1

    Enum.reduce(members, dp, fn first, acc ->
      rest_mask = bxor(mask, 1 <<< first)
      rest_members = Enum.reject(members, &(&1 == first))

      best =
        rest_members
        |> Enum.map(fn next ->
          {sub_energy, sub_path} = Map.fetch!(acc, {rest_mask, next})
          seg_dist = dist_from_matrix(dist_matrix, first + 1, next + 1)

          total =
            drone.consumo +
              segment_energy(seg_dist, drone.velocidade, remaining_after_first) +
              sub_energy

          {total, [first | sub_path]}
        end)
        |> Enum.min_by(fn {energy, path} -> {Float.round(energy, 9), path} end)

      Map.put(acc, {mask, first}, best)
    end)
  end

  defp build_feasible_single_legs(suffix_dp, dist_matrix, drone, n) do
    full_mask = (1 <<< n) - 1

    Enum.reduce(1..full_mask, %{}, fn mask, acc ->
      k = popcount(mask)
      members = mask_to_indices(mask, n)

      {best_energy, best_path} =
        members
        |> Enum.map(fn first ->
          {suffix_energy, path} = Map.fetch!(suffix_dp, {mask, first})
          start_dist = dist_from_matrix(dist_matrix, 0, first + 1)
          total = segment_energy(start_dist, drone.velocidade, k) + suffix_energy
          {total, path}
        end)
        |> Enum.min_by(fn {energy, path} -> {Float.round(energy, 9), path} end)

      if best_energy <= drone.bateria + @epsilon do
        Map.put(acc, mask, {best_energy, best_path})
      else
        acc
      end
    end)
  end

  defp partition_subsets(feasible_legs, n) do
    full_mask = (1 <<< n) - 1

    dp =
      Enum.reduce(1..full_mask, %{0 => {0.0, 0, []}}, fn mask, acc ->
        lsb = band(mask, -mask)
        best = find_best_subset_split(mask, lsb, feasible_legs, acc)
        Map.put(acc, mask, best)
      end)

    {_energy, _count, legs} = Map.fetch!(dp, full_mask)
    canonicalize_legs(legs)
  end

  defp find_best_subset_split(mask, lsb, feasible_legs, dp) do
    enumerate_submasks(mask, mask, lsb, feasible_legs, dp, nil)
  end

  defp enumerate_submasks(_mask, 0, _lsb, _feasible_legs, _dp, best), do: best

  defp enumerate_submasks(mask, sub, lsb, feasible_legs, dp, best) do
    next_best =
      if band(sub, lsb) != 0 do
        case Map.get(feasible_legs, sub) do
          {leg_energy, leg_path} ->
            {rem_energy, rem_count, rem_legs} = Map.fetch!(dp, bxor(mask, sub))
            candidate = {leg_energy + rem_energy, rem_count + 1, [leg_path | rem_legs]}
            pick_better_partition(best, candidate)

          nil ->
            best
        end
      else
        best
      end

    next_sub = band(sub - 1, mask)
    enumerate_submasks(mask, next_sub, lsb, feasible_legs, dp, next_best)
  end

  defp pick_better_partition(nil, candidate), do: candidate

  defp pick_better_partition({e1, c1, l1} = current, {e2, c2, l2} = candidate) do
    key1 = {Float.round(e1, 9), c1, l1}
    key2 = {Float.round(e2, 9), c2, l2}

    if key2 < key1, do: candidate, else: current
  end

  defp solve_scalable(charging, points, drone, n) do
    giant_tour =
      charging
      |> build_nearest_neighbor_tour(points, n)
      |> refine_tour_two_opt(points)

    giant_tour
    |> optimal_split_dp(charging, points, drone)
    |> Enum.map(&refine_leg_energy(&1, charging, points, drone))
    |> canonicalize_legs()
  end

  defp build_nearest_neighbor_tour(charging, points, n) do
    unvisited = MapSet.new(0..(n - 1))
    do_nearest_neighbor(charging, points, unvisited, [])
  end

  defp do_nearest_neighbor(current, points, unvisited, acc) do
    if MapSet.size(unvisited) == 0 do
      Enum.reverse(acc)
    else
      {next_idx, _dist} =
        unvisited
        |> Enum.map(fn idx -> {idx, euclidean_distance(current, elem(points, idx))} end)
        |> Enum.min_by(fn {idx, dist} -> {Float.round(dist, 9), idx} end)

      next_coord = elem(points, next_idx)

      do_nearest_neighbor(next_coord, points, MapSet.delete(unvisited, next_idx), [next_idx | acc])
    end
  end

  defp refine_tour_two_opt(tour, points) do
    tour_tuple = List.to_tuple(tour)
    n = tuple_size(tour_tuple)

    if n < 4 do
      tour
    else
      do_two_opt_passes(tour_tuple, points, n, 0)
      |> Tuple.to_list()
    end
  end

  defp do_two_opt_passes(tour, _points, _n, pass) when pass >= @max_two_opt_passes, do: tour

  defp do_two_opt_passes(tour, points, n, pass) do
    case find_two_opt_improvement(tour, points, n) do
      {:improved, updated_tour} -> do_two_opt_passes(updated_tour, points, n, pass + 1)
      :unchanged -> tour
    end
  end

  defp find_two_opt_improvement(tour, points, n) do
    Enum.reduce_while(0..(n - 3), :unchanged, fn i, :unchanged ->
      a = elem(points, elem(tour, i))
      b = elem(points, elem(tour, i + 1))
      ab = euclidean_distance(a, b)

      case scan_two_opt_j(tour, points, n, i, a, b, ab) do
        {:improved, updated} -> {:halt, {:improved, updated}}
        :unchanged -> {:cont, :unchanged}
      end
    end)
  end

  defp scan_two_opt_j(tour, points, n, i, a, b, ab) do
    Enum.reduce_while((i + 2)..(n - 1), :unchanged, fn j, :unchanged ->
      c = elem(points, elem(tour, j))

      gain =
        if j + 1 < n do
          d = elem(points, elem(tour, j + 1))
          ab + euclidean_distance(c, d) - (euclidean_distance(a, c) + euclidean_distance(b, d))
        else
          ab - euclidean_distance(a, c)
        end

      if gain > @epsilon do
        {:halt, {:improved, reverse_subtuple(tour, i + 1, j)}}
      else
        {:cont, :unchanged}
      end
    end)
  end

  defp reverse_subtuple(tuple, left, right) do
    list = Tuple.to_list(tuple)
    prefix = Enum.slice(list, 0, left)
    middle = list |> Enum.slice(left, right - left + 1) |> Enum.reverse()
    suffix = Enum.drop(list, right + 1)
    List.to_tuple(prefix ++ middle ++ suffix)
  end

  defp optimal_split_dp(tour, charging, points, drone) do
    n = length(tour)
    tour_tuple = List.to_tuple(tour)
    initial_dp = %{0 => {0.0, 0, []}}

    final_dp =
      Enum.reduce(0..(n - 1), initial_dp, fn i, dp_acc ->
        {base_energy, base_count, base_legs} = Map.fetch!(dp_acc, i)

        extend_split_legs(
          i,
          i,
          n,
          tour_tuple,
          charging,
          points,
          drone,
          [],
          base_energy,
          base_count,
          base_legs,
          dp_acc
        )
      end)

    {_energy, _count, legs_reversed} = Map.fetch!(final_dp, n)
    Enum.reverse(legs_reversed)
  end

  defp extend_split_legs(
         _i,
         j,
         n,
         _tour,
         _charging,
         _points,
         _drone,
         _rev_seq,
         _base_e,
         _base_c,
         _base_legs,
         dp
       )
       when j >= n,
       do: dp

  defp extend_split_legs(
         i,
         j,
         n,
         tour,
         charging,
         points,
         drone,
         rev_seq,
         base_e,
         base_c,
         base_legs,
         dp
       ) do
    next_rev = [elem(tour, j) | rev_seq]
    forward = Enum.reverse(next_rev)

    eval_fwd = evaluate_leg(forward, charging, points, drone)

    eval_rev =
      if length(forward) > 1, do: evaluate_leg(next_rev, charging, points, drone), else: eval_fwd

    {best_seq, best_e} =
      if eval_rev.consumo + @epsilon < eval_fwd.consumo do
        {next_rev, eval_rev.consumo}
      else
        {forward, eval_fwd.consumo}
      end

    if best_e <= drone.bateria + @epsilon do
      candidate = {base_e + best_e, base_c + 1, [best_seq | base_legs]}
      updated_dp = Map.update(dp, j + 1, candidate, &pick_better_partition(&1, candidate))

      extend_split_legs(
        i,
        j + 1,
        n,
        tour,
        charging,
        points,
        drone,
        next_rev,
        base_e,
        base_c,
        base_legs,
        updated_dp
      )
    else
      dp
    end
  end

  defp refine_leg_energy(leg, charging, points, drone) do
    reversed = Enum.reverse(leg)
    e_leg = evaluate_leg(leg, charging, points, drone).consumo
    e_rev = evaluate_leg(reversed, charging, points, drone).consumo

    {best_leg, best_energy} =
      if e_rev + @epsilon < e_leg, do: {reversed, e_rev}, else: {leg, e_leg}

    if length(best_leg) >= 3 and length(best_leg) <= @max_intra_leg_opt_size do
      do_intra_leg_two_opt(best_leg, best_energy, charging, points, drone)
    else
      best_leg
    end
  end

  defp do_intra_leg_two_opt(leg, current_energy, charging, points, drone) do
    len = length(leg)
    tuple_leg = List.to_tuple(leg)

    improvement =
      Enum.reduce_while(0..(len - 2), nil, fn i, _acc ->
        case find_better_leg_reversal(tuple_leg, i, len, current_energy, charging, points, drone) do
          {:improved, new_leg, new_energy} -> {:halt, {:improved, new_leg, new_energy}}
          nil -> {:cont, nil}
        end
      end)

    case improvement do
      {:improved, new_leg, new_energy} ->
        do_intra_leg_two_opt(new_leg, new_energy, charging, points, drone)

      nil ->
        leg
    end
  end

  defp find_better_leg_reversal(tuple_leg, i, len, current_energy, charging, points, drone) do
    Enum.reduce_while((i + 1)..(len - 1), nil, fn j, _acc ->
      candidate = reverse_subtuple(tuple_leg, i, j) |> Tuple.to_list()
      energy = evaluate_leg(candidate, charging, points, drone).consumo

      if energy + @epsilon < current_energy and energy <= drone.bateria + @epsilon do
        {:halt, {:improved, candidate, energy}}
      else
        {:cont, nil}
      end
    end)
  end

  defp build_final_result(leg_sequences, charging, points, drone) do
    legs = Enum.map(leg_sequences, &evaluate_leg(&1, charging, points, drone))

    %{
      legs: legs,
      consumo_total: legs |> Enum.map(& &1.consumo) |> Enum.sum() |> round_metric(),
      distancia_total: legs |> Enum.map(& &1.distancia) |> Enum.sum() |> round_metric(),
      tempo_total: legs |> Enum.map(& &1.tempo) |> Enum.sum() |> round_metric()
    }
  end

  defp canonicalize_legs(legs) do
    Enum.sort_by(legs, fn [first | _] = leg -> {first, leg} end)
  end

  defp segment_energy(dist, speed, remaining_deliveries) do
    payload_factor = 1.0 + @payload_weight_factor * remaining_deliveries
    dist * (1.0 / speed + @drag_coefficient) * payload_factor
  end

  defp euclidean_distance({x1, y1}, {x2, y2}) do
    dx = x2 - x1
    dy = y2 - y1
    :math.sqrt(dx * dx + dy * dy)
  end

  defp round_metric(value), do: Float.round(value * 1.0, 4)

  defp popcount(0), do: 0
  defp popcount(mask), do: 1 + popcount(band(mask, mask - 1))

  defp mask_to_indices(mask, n) do
    0..(n - 1)
    |> Enum.filter(&(band(mask, 1 <<< &1) != 0))
  end
end
