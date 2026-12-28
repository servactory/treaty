# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `cast:` option converts the value to another type. The attribute keeps the type that is sent:
          # `string :starts_at, cast: :datetime` accepts a string and gives the service a `DateTime`.
          #
          # - `integer` to `string`, to `boolean` (`0` is `false`, any other number `true`), and to `date`, `time` and
          #   `datetime` (seconds since the Unix epoch)
          # - `string` to `integer`: a sign and decimal digits, `"010"` is `10`; to `date`, `time` and `datetime`:
          #   what the `format:` of the same name accepts; and to `boolean`: `true`, `1`, `yes`, `on` and `false`, `0`,
          #   `no`, `off` in any case
          # - `boolean` to `string` and to `integer`, `1` or `0`
          # - `date`, `time` and `datetime` to one another, to `string` (ISO 8601) and to `integer` (seconds since
          #   the Unix epoch)
          #
          # Each of these types can be cast to itself. `object` and `array` cannot be cast.
          #
          # Whitespace around an integer or a boolean in a string is ignored. Around a date, a time or a datetime it is
          # an error.
          #
          # The results are `Date`, `Time` and `DateTime`, never `ActiveSupport::TimeWithZone`. A value with an offset
          # keeps it. A value without one, such as a date, a number or `"2025-01-15T10:30:00"`, is in `Time.zone`.
          # A date becomes midnight, and a time without a date, `"10:30"`, is today.
          #
          # `nil` stays `nil`. An empty string sent for a `string` counts as `nil`, unless the cast is to `string`:
          # an optional attribute is then `nil` or its `default:`. Any other value that cannot be converted is rejected:
          # in a request with {Exceptions::Validation}, in a response and for a result of `computed:` with
          # {Exceptions::Execution}. The original exception is in `cause`, except where {Exceptions::Execution} says
          # that it has none.
          #
          # A conversion of a date or a time fails only if the value is of a class of the application, whose own method
          # fails. The value is not to blame then, and `message:` is not used, unless `transform:` made the value of
          # what the client sent. In a response any exception of the method raises {Exceptions::Execution}. In
          # a request `fail!` of Servactory raises {Exceptions::Failure}, an exception that has a status in Rails
          # {Exceptions::Rejection} with that status, and any other {Exceptions::Execution}. A string or a number of
          # such a class is different: if its own method fails in a conversion, it counts as a value that cannot be
          # converted.
          #
          # The cast runs after all checks, after `computed:` and after `transform:`. They may return a value of another
          # type than the attribute has, and then its own class decides: a `string` for which they returned `7` is cast
          # as an `integer`. So is any other number: `7.6` gives the integer `7`. An object of a class that is not in
          # the list above, such as a model, an array or a symbol, is rejected, whatever methods it has for
          # a conversion, such as `to_i` or `to_s`.
          #
          # @example
          #   string :starts_on, cast: :date
          #   string :age, cast: { to: :integer, message: "Enter a number" }
          #
          #   # { "starts_on": "2025-01-15", "age": "30" }
          #   # the service receives { starts_on: Date.new(2025, 1, 15), age: 30 }
          #
          #   # { "starts_on": "2025-01-15", "age": "ten" }
          #   # raises Validation: Enter a number
          class CastModifier < Treaty::Entity::Attribute::Option::Base # rubocop:disable Metrics/ClassLength
            ALLOWED_CAST_TYPES = %i[integer string boolean date time datetime].freeze

            CONVERSIONS = {
              integer: {
                integer: ->(value:) { Integer(value) },
                string: ->(value:) { value.to_s },
                boolean: ->(value:) { value != 0 },
                date: ->(value:) { Tools::Iso8601.zone.at(value).to_date },
                time: ->(value:) { time_from(Tools::Iso8601.zone.at(value)) },
                datetime: ->(value:) { Tools::Iso8601.zone.at(value).to_datetime }
              },
              string: {
                string: ->(value:) { value },
                integer: ->(value:) { parse_integer(value) },
                boolean: ->(value:) { parse_boolean(value) },
                date: ->(value:) { Tools::Iso8601.date(value) },
                time: ->(value:) { Tools::Iso8601.time(value) },
                datetime: ->(value:) { Tools::Iso8601.datetime(value) }
              },
              boolean: {
                boolean: ->(value:) { value },
                string: ->(value:) { value.to_s },
                integer: ->(value:) { value ? 1 : 0 }
              },
              date: {
                date: ->(value:) { value },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { midnight_of(value).to_i },
                time: ->(value:) { time_from(midnight_of(value)) },
                datetime: ->(value:) { midnight_of(value).to_datetime.gregorian }
              },
              time: {
                time: ->(value:) { time_from(value) },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { value.to_i },
                date: ->(value:) { value.to_date },
                datetime: ->(value:) { value.to_datetime }
              },
              datetime: {
                datetime: ->(value:) { value.to_datetime },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { value.to_i },
                date: ->(value:) { value.to_date },
                time: ->(value:) { time_from(value) }
              }
            }.each_value(&:freeze).freeze
            private_constant :CONVERSIONS

            MOMENTS = %i[date time datetime].freeze
            private_constant :MOMENTS

            class << self
              # @return [Symbol]
              def value_key
                :to
              end

              private

              # Reads only decimal numbers: `"010"` is 10, and `"0x10"` is rejected.
              def parse_integer(value)
                number = Integer(value, 10)
                # Even with the base Ruby reads "1_000" and "0d10".
                reject_value!(value, :integer) if value.match?(/[_d]/i)

                number
              end

              # Neither the case nor spaces around the word matter, and any other word is rejected.
              def parse_boolean(value)
                normalized = value.downcase.strip

                return true if %w[true 1 yes on].include?(normalized)
                return false if %w[false 0 no off].include?(normalized)

                reject_value!(value, :boolean)
              end

              # A lambda in `message:` gets this text as `error`.
              def reject_value!(value, type)
                raise ArgumentError, I18n.t("treaty.attributes.modifiers.cast.invalid_value", value:, type:)
              end

              # A date has no zone, so its midnight is that of `Time.zone`.
              def midnight_of(date)
                date.in_time_zone(Tools::Iso8601.zone)
              end

              # `to_time` would depend on a setting of the application and could give the zone of the server.
              def time_from(value)
                value.instance_of?(Time) ? value : value.getlocal(value.utc_offset)
              end
            end

            # @return [void]
            # @raise [Exceptions::Definition] if the target is not a `Symbol` or there is no such conversion
            def validate_schema!
              target_type = option_value

              unless target_type.is_a?(Symbol)
                reject_declaration!("treaty.attributes.modifiers.cast.invalid_type", type: target_type.class.to_s)
              end

              validate_conversion!(@attribute_type, target_type)
            end

            # The default is used as it is, so it must already have the target type.
            #
            # @param value [Object]
            # @return [void]
            # @raise [Exceptions::Definition] if the value has another type
            def validate_default!(value)
              return if Validators::TypeValidator.match?(option_value, value)

              reject_declaration!(
                "treaty.attributes.modifiers.default.invalid_cast_type",
                expected: option_value,
                type: text_of(value.class)
              )
            end

            # @param value [Object] what was sent for the attribute
            # @return [Object, nil] the value to check and to convert: `nil` in place of an empty string that has no
            #   meaning in the target type
            def incoming_value(value)
              value == "" && @attribute_type == :string && option_value != :string ? nil : value
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [Object, nil] the converted value, `nil` for `nil`
            # @raise [Exceptions::Base] if the value cannot be converted
            # @raise [StandardError] what a method of a date or a time raises if the client did not send the value.
            #   {Validation::Base#validate!} passes it through {Boundary}.
            def transform_value(value, scope)
              return value if value.nil?

              type = type_of(value)
              conversion_for(value, type).call(value:)
            rescue StandardError => e
              # The class of the exception tells nothing: an application can give a status to `ArgumentError` too, which
              # `Integer("ten")` raises.
              raise unless scope.fault.client? || unreadable?(type)

              reject_conversion!(scope, value, e)
            end

            private

            # Checks each type first, so that the text can say which of the two is wrong.
            def validate_conversion!(from, to)
              validate_castable!(from, "treaty.attributes.modifiers.cast.source_not_supported", source_type: from)
              validate_castable!(to, "treaty.attributes.modifiers.cast.target_not_supported", target_type: to)
              return if conversion_supported?(from, to)

              reject_declaration!("treaty.attributes.modifiers.cast.conversion_not_supported", from:, to:)
            end

            # Rejects the types that have no conversions at all, `:object` and `:array`, and unknown names.
            def validate_castable!(type, key, **details)
              return if ALLOWED_CAST_TYPES.include?(type)

              reject_declaration!(key, **details, allowed: ALLOWED_CAST_TYPES.join(", "))
            end

            # The text names the type of the attribute, even if the value has another one.
            def reject_conversion!(scope, value, error)
              reject!(
                scope,
                "treaty.attributes.modifiers.cast.conversion_error",
                cause: error,
                value:,
                from: @attribute_type,
                to: option_value,
                error: error.message
              )
            end

            # Whether a value of this type can have no counterpart in the target type. The type is `nil` if a method of
            # the value has failed before it became known.
            def unreadable?(type)
              return false if type.nil?

              !MOMENTS.include?(type) || !conversion_supported?(type, option_value)
            end

            # Raises `ArgumentError` if there is none: `transform:` can return a value of any class.
            def conversion_for(value, type)
              conversion = CONVERSIONS.dig(type, option_value)
              return conversion if conversion

              # The class stands in place of the value, since `to_s` of an unknown object may do anything.
              raise ArgumentError,
                    I18n.t(
                      "treaty.attributes.modifiers.cast.invalid_value",
                      value: text_of(value.class),
                      type: option_value
                    )
            end

            # A time with a zone is both `time` and `datetime`, so the order matters: the target, then the attribute.
            def type_of(value)
              return option_value if Validators::TypeValidator.match?(option_value, value)
              return @attribute_type if Validators::TypeValidator.match?(@attribute_type, value)
              return :integer if value.is_a?(Numeric)

              ALLOWED_CAST_TYPES.find { |type| Validators::TypeValidator.match?(type, value) } || :unknown
            end

            # Not every pair has a conversion: a boolean does not become a date.
            def conversion_supported?(from_type, to_type)
              CONVERSIONS.dig(from_type, to_type).present?
            end
          end
        end
      end
    end
  end
end
