defmodule DroneRoutesWeb.Api.MissionJSON do
  @moduledoc """
  JSON serialization for calculated missions and flight legs.
  """

  alias DroneRoutes.Missions.{Mission, MissionLeg}
  alias DroneRoutesWeb.Api.{DroneJSON, MapJSON}

  @doc """
  Renders a summarized list of missions for the authenticated user.
  """
  @spec index(%{missions: [Mission.t()]}) :: map()
  def index(%{missions: missions}) do
    %{missions: Enum.map(missions, &summary_data/1)}
  end

  @doc """
  Renders the complete detail of a mission, optionally including the calculation
  resolution status (`created`, `reused`, or `recalculated`).
  """
  @spec show(map()) :: map()
  def show(%{mission: %Mission{} = mission, status: status}) do
    %{
      status: Atom.to_string(status),
      mission: detail_data(mission)
    }
  end

  def show(%{mission: %Mission{} = mission}) do
    %{mission: detail_data(mission)}
  end

  defp summary_data(%Mission{} = mission) do
    ordered_legs = Enum.sort_by(mission.legs, & &1.leg_order)

    %{
      id: mission.id,
      drone_id: mission.drone_id,
      map_id: mission.map_id,
      drone_nome: mission.drone.nome,
      mapa_nome: mission.map.nome,
      total_pernas: length(ordered_legs),
      consumo_total: Float.round(mission.consumo_total, 2),
      distancia_total: Float.round(mission.distancia_total, 2),
      tempo_total: Float.round(mission.tempo_total, 2),
      pernas: Enum.map(ordered_legs, & &1.point_indices)
    }
  end

  defp detail_data(%Mission{} = mission) do
    ordered_legs = Enum.sort_by(mission.legs, & &1.leg_order)

    %{
      id: mission.id,
      drone_id: mission.drone_id,
      map_id: mission.map_id,
      consumo_total: Float.round(mission.consumo_total, 2),
      distancia_total: Float.round(mission.distancia_total, 2),
      tempo_total: Float.round(mission.tempo_total, 2),
      drone: DroneJSON.data(mission.drone),
      mapa: MapJSON.data(mission.map),
      pernas: Enum.map(ordered_legs, & &1.point_indices),
      pernas_detalhes: Enum.map(ordered_legs, &leg_data/1)
    }
  end

  defp leg_data(%MissionLeg{} = leg) do
    %{
      ordem: leg.leg_order,
      pontos: leg.point_indices,
      consumo: Float.round(leg.consumo, 2),
      distancia: Float.round(leg.distancia, 2),
      tempo: Float.round(leg.tempo, 2)
    }
  end
end
