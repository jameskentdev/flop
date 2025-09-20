defmodule Flop.FilterOrCombinator do
  @moduledoc """
  Helper module for handling polymorphic casting of Filter and Combinator types.

  This module provides functionality to cast parameters into either Filter or
  Combinator structs with proper validation, eliminating code duplication across
  the codebase.
  """

  alias Flop.Combinator
  alias Flop.Filter

  @doc """
  Casts polymorphic filters in a changeset.

  Handles both string and atom key parameters for the :filters field.
  """
  @spec cast(Ecto.Changeset.t(), map(), keyword()) :: Ecto.Changeset.t()
  def cast(changeset, params, opts \\ [])

  def cast(changeset, params, opts) do
    filters = params["filters"] || params[:filters]

    case filters do
      filters when is_list(filters) ->
        {:ok, cast_filters} = cast_filters_list(filters, opts)

        changeset_with_filters =
          Ecto.Changeset.put_change(changeset, :filters, cast_filters)

        has_invalid_filters =
          Enum.any?(cast_filters, fn
            %Ecto.Changeset{valid?: false} -> true
            _ -> false
          end)

        if has_invalid_filters do
          Ecto.Changeset.add_error(
            changeset_with_filters,
            :filters,
            "contains invalid filters or combinators"
          )
        else
          changeset_with_filters
        end

      _ ->
        changeset
    end
  end

  defp cast_filters_list(filters, opts) when is_list(filters) do
    changesets = Enum.map(filters, &cast_single(&1, opts))
    {:ok, changesets}
  end

  defp cast_single(%{"field" => _, "value" => _} = params, opts) do
    Filter.changeset(%Filter{}, params, opts)
  end

  defp cast_single(%{"type" => _, "filters" => _} = params, _opts) do
    Combinator.changeset(%Combinator{filters: []}, params)
  end

  defp cast_single(%{field: _, op: _} = params, opts) when is_map(params) do
    cast_single(stringify_keys(params), opts)
  end

  defp cast_single(%{type: _, filters: _} = params, opts) when is_map(params) do
    cast_single(stringify_keys(params), opts)
  end

  defp cast_single(%struct{} = item, _opts)
       when struct in [Filter, Combinator] do
    item
  end

  defp cast_single(%{"field" => _} = params, opts) do
    Filter.changeset(%Filter{}, params, opts)
  end

  defp cast_single(%{field: _} = params, opts) do
    cast_single(stringify_keys(params), opts)
  end

  defp cast_single(%{"type" => _} = params, _opts) do
    Combinator.changeset(%Combinator{filters: []}, params)
  end

  defp cast_single(%{type: _} = params, opts) do
    cast_single(stringify_keys(params), opts)
  end

  defp cast_single(params, opts) when is_map(params) do
    Filter.changeset(%Filter{}, stringify_keys(params), opts)
  end

  defp cast_single(_params, _opts) do
    %Filter{}
    |> Ecto.Changeset.change()
    |> Ecto.Changeset.add_error(:base, "must be a map")
  end

  defp stringify_keys(map) do
    Map.new(map, fn {k, v} -> {to_string(k), v} end)
  end
end
