# frozen_string_literal: true

# Values of every attribute type. The list of types comes from the library and the values are written by hand.
# While a new type has no entry here, the spec files that go through all types fail to load with `KeyError`.
module TypeCatalog
  # Values of one type.
  #
  # @attr_reader [Array] valid values that pass and stay as they are
  # @attr_reader [Array] invalid values of a wrong class; declare the attribute optional to check them, so that only
  #   the check of the type can reject them
  # @attr_reader [Object, nil] empty the value of the right class that is not enough for `required`, if there is one
  # @attr_reader [Proc, nil] block the attributes that an object or an array needs, `nil` for a scalar type
  Entry = Data.define(:valid, :invalid, :empty, :block) do
    def initialize(valid:, invalid:, empty: nil, block: nil)
      super
    end
  end

  DATE = Date.new(2025, 1, 15)
  TIME = Time.utc(2025, 1, 15, 10, 30)
  DATETIME = DateTime.new(2025, 1, 15, 10, 30)

  ENTRIES = {
    string: Entry.new(
      valid: %w[Hello 1 true],
      invalid: [1, :hello, ["Hello"], { title: "Hello" }],
      empty: ""
    ),
    integer: Entry.new(valid: [1, 2**64], invalid: ["1", 1.5, true]),
    boolean: Entry.new(valid: [true, false], invalid: [1, 0, "true"]),
    date: Entry.new(valid: [DATE], invalid: [DATETIME, TIME, "2025-01-15", 20_250_115]),
    time: Entry.new(valid: [TIME], invalid: [DATE, DATETIME, "2025-01-15T10:30:00Z", 1_736_937_000]),
    datetime: Entry.new(valid: [DATETIME], invalid: [DATE, TIME, "2025-01-15T10:30:00Z", 1_736_937_000]),
    object: Entry.new(
      valid: [{ title: "Hello" }],
      invalid: [[{ title: "Hello" }], "Hello"],
      empty: {},
      block: proc { string :title }
    ),
    array: Entry.new(
      valid: [%w[ruby rails]],
      invalid: [{}, "Hello"],
      empty: [],
      block: proc { string :_self }
    )
  }.freeze

  # @return [Array<Symbol>] every type of the library
  def self.types
    Treaty::Entity::Attribute::Option::Validators::TypeValidator::ALLOWED_TYPES
  end

  # @return [Array<Symbol>] the types without attributes of their own
  def self.scalar_types
    types.select { |type| fetch(type).block.nil? }
  end

  # @param type [Symbol]
  # @param helpers [Array<Symbol>]
  # @return [Proc] a side for {ContractHelper#build_contract} with one attribute of this type, `field`
  def self.declare(type, *helpers)
    block = fetch(type).block

    proc { attribute(:field, type, *helpers, &block) }
  end

  # @param type [Symbol]
  # @return [Entry]
  # @raise [KeyError] if the type has no entry
  def self.fetch(type)
    ENTRIES.fetch(type)
  end
end
