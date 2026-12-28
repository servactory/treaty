# frozen_string_literal: true

# The five places in a contract where an attribute can stand: how to declare it there and how to send its value.
#
# Except for `:self`, a valid string `note` stands next to the attribute. It keeps the object around the attribute
# from being empty when the attribute itself is not sent.
#
# @example
#   level = LevelCatalog.fetch(:element)
#
#   level.declare(:string, :required, in: %w[a b]) # => a block for `build_contract(request: ...)`
#   level.wrap("a")                                # => { posts: [{ note: "Note", field: "a" }] }
#   level.wrap(LevelCatalog::ABSENT)               # => { posts: [{ note: "Note" }] }
#   level.wrap("a", as: :other)                    # => { posts: [{ note: "Note", other: "a" }] }
module LevelCatalog
  # Stands for the value of an attribute that is not sent, unlike `nil`, which is sent as `null`.
  ABSENT = Object.new.tap { |absent| def absent.inspect = "an absent value" }.freeze

  # A level whose attribute has a name.
  #
  # @attr_reader [String] title the place in words, for names of examples
  # @attr_reader [Proc] container takes the block with the attribute and returns the block that puts it in its place
  # @attr_reader [Proc] payload takes the hash with the value and returns the data that puts it in its place
  Field = Data.define(:title, :container, :payload) do
    # @param type [Symbol]
    # @param helpers [Array<Symbol>]
    # @param options [Hash]
    # @param block [Proc, nil] attributes of an object or an array
    # @return [Proc] a side for {ContractHelper#build_contract}
    def declare(type, *helpers, **options, &block)
      container.call(
        proc do
          string :note
          attribute(:field, type, *helpers, **options, &block)
        end
      )
    end

    # @param value [Object] {ABSENT} leaves the attribute out
    # @param as [Symbol] the name the value stands under
    # @return [Hash]
    def wrap(value, as: :field)
      payload.call(value.equal?(ABSENT) ? { note: "Note" } : { note: "Note", as => value })
    end
  end

  # The level of an array whose elements are values. The attribute has no name there: `:_self` stands for it.
  #
  # @attr_reader [String] title the place in words, for names of examples
  Element = Data.define(:title) do
    # @param (see Field#declare)
    # @return (see Field#declare)
    def declare(type, *helpers, **options, &block)
      proc do
        array(:list, :required) { attribute(:_self, type, *helpers, **options, &block) }
      end
    end

    # @param value [Object]
    # @return [Hash]
    # @raise [ArgumentError] an element of an array can neither be absent nor have a name
    def wrap(value, as: nil)
      raise ArgumentError, "An element of an array is always sent and has no name" if value.equal?(ABSENT) || as

      { list: [value] }
    end
  end

  LEVELS = {
    root: Field.new(
      title: "the root",
      container: ->(field) { field },
      payload: ->(data) { data }
    ),
    object: Field.new(
      title: "an object",
      container: ->(field) { proc { object(:post, :required, &field) } },
      payload: ->(data) { { post: data } }
    ),
    element: Field.new(
      title: "an object in an array",
      container: ->(field) { proc { array(:posts, :required, &field) } },
      payload: ->(data) { { posts: [data] } }
    ),
    self: Element.new(title: "an array of values"),
    group: Field.new(
      title: "a group",
      container: ->(field) { proc { object(:_self, :required, &field) } },
      payload: ->(data) { data }
    )
  }.freeze

  # @return [Array<Symbol>]
  def self.names
    LEVELS.keys
  end

  # @param name [Symbol]
  # @return [Field, Element]
  # @raise [KeyError] if there is no such level
  def self.fetch(name)
    LEVELS.fetch(name)
  end
end
