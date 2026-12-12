defmodule DroneRoutesWeb.Api.ChangesetJSON do
  @moduledoc """
  JSON presenter for `Ecto.Changeset` validation errors.
  """

  @doc """
  Renders changeset validation errors as a structured map and a human-readable
  summary message.
  """
  @spec error(%{changeset: Ecto.Changeset.t()}) :: map()
  def error(%{changeset: changeset}) do
    errors =
      Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
        translate_changeset_error(msg, opts)
      end)

    %{
      error: build_summary_message(errors),
      errors: errors
    }
  end

  defp translate_changeset_error(msg, opts) do
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", format_error_value(value))
    end)
  end

  defp format_error_value(value) when is_list(value), do: Enum.join(value, ", ")
  defp format_error_value(value), do: to_string(value)

  defp build_summary_message(errors) do
    case flatten_errors(errors) do
      [] -> "Dados inválidos."
      messages -> Enum.join(messages, "; ")
    end
  end

  defp flatten_errors(errors) when is_map(errors) do
    Enum.flat_map(errors, fn {field, value} ->
      format_field_errors(field, value)
    end)
  end

  defp format_field_errors(field, messages) when is_list(messages) do
    Enum.flat_map(messages, fn
      msg when is_binary(msg) -> ["#{field}: #{msg}"]
      nested when is_map(nested) -> flatten_errors(nested)
    end)
  end

  defp format_field_errors(_field, _other), do: []
end
