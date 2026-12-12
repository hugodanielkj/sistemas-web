defmodule DroneRoutesWeb.Api.DroneJSON do
  @moduledoc """
  JSON serialization for drone resources.
  """

  alias DroneRoutes.Fleet.Drone

  @doc """
  Renders a list of drones.
  """
  @spec index(%{drones: [Drone.t()]}) :: map()
  def index(%{drones: drones}) do
    %{drones: Enum.map(drones, &data/1)}
  end

  @doc """
  Renders a single drone.
  """
  @spec show(%{drone: Drone.t()}) :: map()
  def show(%{drone: %Drone{} = drone}) do
    %{drone: data(drone)}
  end

  @doc """
  Serializes a `%Drone{}` struct into a JSON-friendly map.
  """
  @spec data(Drone.t()) :: map()
  def data(%Drone{} = drone) do
    %{
      id: drone.id,
      nome: drone.nome,
      consumo: drone.consumo,
      velocidade: drone.velocidade,
      bateria: drone.bateria
    }
  end
end
