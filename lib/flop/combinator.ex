defmodule Flop.Combinator do
  @moduledoc """
  Defines a combinator for boolean logic on filters.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias Ecto.Changeset
  alias Flop.FilterOrCombinator

  @typedoc """
  Represents a combinator for applying boolean logic to filters.

  ### Fields

  - `type`: The boolean operator to apply to the filters (`:and` or `:or`).
  - `filters`: A list of filters or nested combinators to combine.
  """
  @type t :: %__MODULE__{
          type: combinator_type | nil,
          filters: [Flop.Filter.t() | t()] | nil
        }

  @typedoc """
  Represents valid combinator types.

  | Type  | Description                      |
  | :---- | :------------------------------- |
  | `:and`| Combines filters with AND logic  |
  | `:or` | Combines filters with OR logic   |
  """
  @type combinator_type :: :and | :or

  @combinator_types [:and, :or]

  @primary_key false
  embedded_schema do
    field :type, Ecto.Enum, values: @combinator_types
    field :filters, {:array, :map}
  end

  @doc false
  @spec changeset(__MODULE__.t(), map) :: Changeset.t()
  def changeset(combinator, %{} = params) do
    combinator
    |> cast(params, [:type])
    |> FilterOrCombinator.cast(params)
    |> validate_required([:type])
    |> validate_filters_not_empty()
  end

  defp validate_filters_not_empty(changeset) do
    filters = get_field(changeset, :filters)
    is_list = is_list(filters)
    length = if is_list, do: length(filters), else: 0

    cond do
      is_list and length == 0 ->
        add_error(
          changeset,
          :filters,
          "must have at least two filters or one combinator"
        )

      is_list and length == 1 ->
        case List.first(filters) do
          %Ecto.Changeset{data: %__MODULE__{}} ->
            changeset

          %__MODULE__{} ->
            changeset

          _ ->
            add_error(
              changeset,
              :filters,
              "must have at least two filters or one combinator"
            )
        end

      true ->
        changeset
    end
  end
end
