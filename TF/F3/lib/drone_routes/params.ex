defmodule DroneRoutes.Params do
  @moduledoc """
  Shared parameter parsing helpers used across domain contexts to avoid
  duplicated validation logic and dynamic atom creation.
  """

  @doc """
  Parses an integer or numeric string into a strictly positive integer ID.

  Returns `{:ok, id}` for positive integers or `{:error, :not_found}` otherwise.
  """
  @spec parse_positive_id(term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def parse_positive_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  def parse_positive_id(id) when is_binary(id) do
    case Integer.parse(String.trim(id)) do
      {parsed, ""} when parsed > 0 -> {:ok, parsed}
      _ -> {:error, :not_found}
    end
  end

  def parse_positive_id(_invalid), do: {:error, :not_found}
end
