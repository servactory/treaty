# frozen_string_literal: true

# Values of every attribute type. The list of types comes from the library and the values are written by hand.
# While a new type has no entry here, the spec files that go through all types fail to load with `KeyError`.
module TypeCatalog
  # Values of one type.
  #
  # @attr_reader [String] name the type in the message about a wrong value
  # @attr_reader [Array] valid values that pass and stay as they are
  # @attr_reader [Array] invalid values of a wrong class
  # @attr_reader [Proc, nil] block the attributes that an object or an array needs, `nil` for a scalar type
  Entry = Data.define(:name, :valid, :invalid, :block) do
    def initialize(name:, valid:, invalid:, block: nil)
      super
    end
  end

  DATE = Date.new(2025, 1, 15)
  TIME = Time.utc(2025, 1, 15, 10, 30)
  DATETIME = DateTime.new(2025, 1, 15, 10, 30)

  ENTRIES = {
    string: Entry.new(name: "a String", valid: ["Hello"], invalid: [1]),
    integer: Entry.new(name: "an Integer", valid: [1], invalid: ["1", 1.5]),
    boolean: Entry.new(name: "a Boolean (true or false)", valid: [true, false], invalid: [1, "true"]),
    date: Entry.new(name: "a Date", valid: [DATE], invalid: [DATETIME, "2025-01-15"]),
    time: Entry.new(name: "a Time", valid: [TIME], invalid: [DATETIME, DATE]),
    datetime: Entry.new(name: "a DateTime", valid: [DATETIME], invalid: [TIME, DATE]),
    object: Entry.new(
      name: "a Hash (object)", valid: [{ title: "Hello" }], invalid: [["Hello"], "Hello"],
      block: proc { string :title }
    ),
    array: Entry.new(name: "an Array", valid: [%w[ruby rails]], invalid: [{}, "Hello"], block: proc { string :_self })
  }.freeze

  # @return [Array<Symbol>] every type of the library
  def self.types
    Treaty::Entity::Attribute::Option::Validators::TypeValidator::ALLOWED_TYPES
  end

  # @param type [Symbol]
  # @return [Proc] a side for {ContractHelper#build_contract} with one attribute of this type, `field`
  def self.declare(type)
    block = fetch(type).block

    proc { attribute(:field, type, &block) }
  end

  # @param type [Symbol]
  # @return [Entry]
  # @raise [KeyError] if the type has no entry
  def self.fetch(type)
    ENTRIES.fetch(type)
  end
end
