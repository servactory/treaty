# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # Checks that the value has the type of the attribute. It runs for every attribute, the `type:` option is
          # needed only to give it a `message:`.
          #
          # - `integer` - `Integer`
          # - `string` - `String`
          # - `boolean` - `true` or `false`
          # - `object` - `Hash`
          # - `array` - `Array`
          # - `date` - `Date`, but not `DateTime`, which is its subclass
          # - `time` - `Time` or `ActiveSupport::TimeWithZone`
          # - `datetime` - `DateTime` or `ActiveSupport::TimeWithZone`, which is what `Time.current` returns
          #
          # Nothing is converted here: `"1"` is not an `integer`, {Modifiers::CastModifier} is for that. `nil` is not
          # checked, {RequiredValidator} decides about it.
          #
          # @example
          #   integer :age
          #   object :address, type: { is: Hash, message: "Send an object" } do
          #     string :city
          #   end
          #
          #   # { "age": "30", "address": { "city": "Oslo" } }
          #   # raises Validation: Attribute 'age' must be an Integer, got String
          #
          #   # { "age": 30, "address": "Oslo" }
          #   # raises Validation: Send an object
          class TypeValidator < Treaty::Entity::Attribute::Option::Base
            CLASSES = {
              integer: [Integer],
              string: [String],
              boolean: [TrueClass, FalseClass],
              object: [Hash],
              array: [Array],
              date: [Date],
              time: [Time, ActiveSupport::TimeWithZone],
              datetime: [DateTime, ActiveSupport::TimeWithZone]
            }.freeze

            ALLOWED_TYPES = CLASSES.keys.freeze

            # @param type [Symbol] one of {ALLOWED_TYPES}
            # @param value [Object]
            # @return [Boolean] whether an attribute of this type accepts the value, `false` for `nil`
            def self.match?(type, value)
              return false if type == :date && value.is_a?(DateTime)

              CLASSES.fetch(type).any? { |expected| value.is_a?(expected) }
            end

            # @return [void]
            # @raise [Exceptions::Validation] if there is no such type
            def validate_schema!
              return if ALLOWED_TYPES.include?(@attribute_type)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.validators.type.unknown_type",
                      type: @attribute_type,
                      attribute: @attribute_name,
                      allowed: ALLOWED_TYPES.join(", ")
                    )
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the value has another type
            def validate_value!(value, scope)
              return if value.nil?
              return if self.class.match?(@attribute_type, value)

              reject!(
                scope,
                "treaty.attributes.validators.type.mismatch.#{@attribute_type}",
                value:,
                expected_type: @attribute_type,
                actual_type: value.class
              )
            end
          end
        end
      end
    end
  end
end
