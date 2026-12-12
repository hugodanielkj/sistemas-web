defmodule DroneRoutes.Maps.Map do
  @moduledoc """
  Ecto schema representing an agricultural operation map owned by a user.

  A map holds a single charging point `(carga_x, carga_y)` and between 1 and
  1000 irrigation points with strictly unique coordinates across the map.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias DroneRoutes.Accounts.User
  alias DroneRoutes.Maps.IrrigationPoint
  alias DroneRoutes.Missions.Mission

  @min_points 1
  @max_points 1000

  @type t :: %__MODULE__{
          id: integer() | nil,
          nome: String.t() | nil,
          carga_x: float() | nil,
          carga_y: float() | nil,
          user_id: integer() | nil,
          irrigation_points: [IrrigationPoint.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "maps" do
    field :nome, :string
    field :carga_x, :float
    field :carga_y, :float

    belongs_to :user, User
    has_many :irrigation_points, IrrigationPoint, on_replace: :delete
    has_many :missions, Mission

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset for creating or updating a map together with its
  irrigation points, enforcing count bounds (1..1000) and coordinate uniqueness.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(map, attrs) when is_map(attrs) do
    normalized = normalize_attrs(attrs)

    map
    |> cast(normalized, [:nome, :carga_x, :carga_y])
    |> update_change(:nome, &String.trim/1)
    |> validate_required([:nome, :carga_x, :carga_y], message: "é obrigatório")
    |> validate_length(:nome, min: 1, max: 120, message: "deve ter entre 1 e 120 caracteres")
    |> cast_assoc(:irrigation_points,
      required: true,
      required_message: "deve conter entre 1 e 1000 pontos de irrigação",
      with: &IrrigationPoint.changeset/2
    )
    |> validate_points_bounds()
    |> validate_unique_coordinates()
    |> foreign_key_constraint(:user_id)
  end

  defp normalize_attrs(attrs) do
    nome = fetch_param(attrs, "nome", :nome)
    {carga_x, carga_y} = extract_charging_coords(attrs)

    raw_points =
      fetch_param(attrs, "pontos", :pontos) ||
        fetch_param(attrs, "irrigation_points", :irrigation_points)

    base = %{
      "nome" => nome,
      "carga_x" => carga_x,
      "carga_y" => carga_y
    }

    case raw_points do
      points when is_list(points) ->
        indexed_points =
          points
          |> Enum.with_index()
          |> Enum.map(&normalize_point/1)

        Map.put(base, "irrigation_points", indexed_points)

      _ ->
        Map.put(base, "irrigation_points", nil)
    end
  end

  defp extract_charging_coords(attrs) do
    case fetch_param(attrs, "carga", :carga) do
      carga when is_map(carga) ->
        {fetch_param(carga, "x", :x), fetch_param(carga, "y", :y)}

      _ ->
        {fetch_param(attrs, "carga_x", :carga_x), fetch_param(attrs, "carga_y", :carga_y)}
    end
  end

  defp normalize_point({point, index}) when is_map(point) do
    %{
      "x" => fetch_param(point, "x", :x),
      "y" => fetch_param(point, "y", :y),
      "position" => index
    }
  end

  defp normalize_point({_invalid, index}), do: %{"x" => nil, "y" => nil, "position" => index}

  defp fetch_param(map, string_key, atom_key) do
    cond do
      Map.has_key?(map, string_key) -> Map.get(map, string_key)
      Map.has_key?(map, atom_key) -> Map.get(map, atom_key)
      true -> nil
    end
  end

  defp validate_points_bounds(changeset) do
    points = get_field(changeset, :irrigation_points) || []
    count = length(points)

    cond do
      count < @min_points ->
        add_error(changeset, :pontos, "deve conter pelo menos #{@min_points} ponto de irrigação")

      count > @max_points ->
        add_error(changeset, :pontos, "pode conter no máximo #{@max_points} pontos de irrigação")

      true ->
        changeset
    end
  end

  defp validate_unique_coordinates(changeset) do
    carga_x = get_field(changeset, :carga_x)
    carga_y = get_field(changeset, :carga_y)
    points = get_field(changeset, :irrigation_points) || []

    if is_number(carga_x) and is_number(carga_y) do
      check_coordinate_collisions(
        changeset,
        {normalize_zero(carga_x), normalize_zero(carga_y)},
        points
      )
    else
      changeset
    end
  end

  defp check_coordinate_collisions(changeset, charging_coord, points) do
    initial_seen = MapSet.new([charging_coord])

    result =
      Enum.reduce_while(points, {:ok, initial_seen}, fn point, {:ok, seen} ->
        evaluate_point_uniqueness(point, charging_coord, seen)
      end)

    case result do
      {:ok, _seen} ->
        changeset

      {:error, message} ->
        add_error(changeset, :pontos, message)
    end
  end

  defp evaluate_point_uniqueness(%IrrigationPoint{x: x, y: y}, charging_coord, seen)
       when is_number(x) and is_number(y) do
    coord = {normalize_zero(x), normalize_zero(y)}

    cond do
      coord == charging_coord ->
        {:halt, {:error, "nenhum ponto de irrigação pode coincidir com o ponto de carregamento"}}

      MapSet.member?(seen, coord) ->
        {:halt, {:error, "não é permitido repetir coordenadas dentro do mesmo mapa"}}

      true ->
        {:cont, {:ok, MapSet.put(seen, coord)}}
    end
  end

  defp evaluate_point_uniqueness(_point, _charging_coord, seen), do: {:cont, {:ok, seen}}

  defp normalize_zero(value), do: value * 1.0 + 0.0
end
