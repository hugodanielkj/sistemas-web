defmodule DroneRoutesWeb.Api.MapJSON do
  @moduledoc """
  JSON serialization for operation maps and their irrigation points.
  """

  alias DroneRoutes.Maps.IrrigationPoint
  alias DroneRoutes.Maps.Map, as: OperationMap

  @doc """
  Renders a list of maps.
  """
  @spec index(%{maps: [OperationMap.t()]}) :: map()
  def index(%{maps: maps}) do
    %{maps: Enum.map(maps, &data/1)}
  end

  @doc """
  Renders a single map.
  """
  @spec show(%{map: OperationMap.t()}) :: map()
  def show(%{map: %OperationMap{} = map}) do
    %{map: data(map)}
  end

  @doc """
  Serializes an `%OperationMap{}` struct matching the front-end coordinate contract.
  """
  @spec data(OperationMap.t()) :: map()
  def data(%OperationMap{} = map) do
    pontos =
      map.irrigation_points
      |> Enum.sort_by(& &1.position)
      |> Enum.map(&point_data/1)

    %{
      id: map.id,
      nome: map.nome,
      carga: %{x: map.carga_x, y: map.carga_y},
      pontos: pontos
    }
  end

  defp point_data(%IrrigationPoint{x: x, y: y}) do
    %{x: x, y: y}
  end
end
