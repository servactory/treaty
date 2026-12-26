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
          # - `string` to `integer`, to `date`, `time` and `datetime`, and to `boolean`: `true`, `1`, `yes`, `on` and
          #   `false`, `0`, `no`, `off` in any case
          # - `boolean` to `string` and to `integer`, `1` or `0`
          # - `date`, `time` and `datetime` to one another, to `string` (ISO 8601) and to `integer` (seconds since
          #   the Unix epoch)
          #
          # Each of these types can be cast to itself, the value stays as it is. `object` and `array` cannot be cast.
          #
          # `nil` stays `nil`. An empty string is not a number, a date or a boolean, so it is rejected like any other
          # value that cannot be converted: in a request with {Exceptions::Validation}, in a response with
          # {Exceptions::Execution}, both with the original exception in `cause`.
          #
          # The cast runs after all checks and after `transform:`. If `transform:` has already returned a value of
          # the target type, the value stays as it is.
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

            # From type to type.
            CONVERSIONS = {
              integer: {
                integer: ->(value:) { value },
                string: ->(value:) { value.to_s },
                boolean: ->(value:) { value != 0 },
                date: ->(value:) { Time.at(value).to_date },
                time: ->(value:) { Time.at(value) },
                datetime: ->(value:) { Time.at(value).to_datetime }
              },
              string: {
                string: ->(value:) { value },
                integer: ->(value:) { Integer(value) },
                boolean: ->(value:) { parse_boolean(value) },
                date: ->(value:) { Date.parse(value) },
                time: ->(value:) { Time.parse(value) },
                datetime: ->(value:) { DateTime.parse(value) }
              },
              boolean: {
                boolean: ->(value:) { value },
                string: ->(value:) { value.to_s },
                integer: ->(value:) { value ? 1 : 0 }
              },
              date: {
                date: ->(value:) { value },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { value.to_time.to_i },
                time: ->(value:) { value.to_time },
                datetime: ->(value:) { value.to_datetime }
              },
              time: {
                time: ->(value:) { value },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { value.to_i },
                date: ->(value:) { value.to_date },
                datetime: ->(value:) { value.to_datetime }
              },
              datetime: {
                datetime: ->(value:) { value },
                string: ->(value:) { value.iso8601 },
                integer: ->(value:) { value.to_i },
                date: ->(value:) { value.to_date },
                time: ->(value:) { value.to_time }
              }
            }.each_value(&:freeze).freeze
            private_constant :CONVERSIONS

            class << self
              private

              def parse_boolean(value)
                normalized = value.to_s.downcase.strip

                return true if %w[true 1 yes on].include?(normalized)
                return false if %w[false 0 no off].include?(normalized)

                raise ArgumentError, "Cannot convert '#{value}' to boolean"
              end
            end

            # @return [void]
            # @raise [Exceptions::Validation] if the target is not a `Symbol` or there is no such conversion
            def validate_schema! # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
              return if @option_schema.nil?

              target_type = option_value

              unless target_type.is_a?(Symbol)
                raise Treaty::Exceptions::Validation,
                      I18n.t(
                        "treaty.attributes.modifiers.cast.invalid_type",
                        attribute: @attribute_name,
                        type: target_type.class
                      )
              end

              unless ALLOWED_CAST_TYPES.include?(@attribute_type)
                raise Treaty::Exceptions::Validation,
                      I18n.t(
                        "treaty.attributes.modifiers.cast.source_not_supported",
                        attribute: @attribute_name,
                        source_type: @attribute_type,
                        allowed: ALLOWED_CAST_TYPES.join(", ")
                      )
              end

              unless ALLOWED_CAST_TYPES.include?(target_type)
                raise Treaty::Exceptions::Validation,
                      I18n.t(
                        "treaty.attributes.modifiers.cast.target_not_supported",
                        attribute: @attribute_name,
                        target_type:,
                        allowed: ALLOWED_CAST_TYPES.join(", ")
                      )
              end

              return if conversion_supported?(@attribute_type, target_type)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.modifiers.cast.conversion_not_supported",
                      attribute: @attribute_name,
                      from: @attribute_type,
                      to: target_type
                    )
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [Object, nil] the converted value, `nil` for `nil`
            # @raise [Exceptions::Base] if the value cannot be converted
            def transform_value(value, scope)
              return value if value.nil? || converted?(value)

              CONVERSIONS.dig(@attribute_type, option_value).call(value:)
            rescue StandardError => e
              reject_conversion!(scope, value, e)
            end

            protected

            # @return [Symbol]
            def value_key
              :to
            end

            private

            def reject_conversion!(scope, value, error)
              reject!(
                scope,
                "treaty.attributes.modifiers.cast.conversion_error",
                value:,
                from: @attribute_type,
                to: option_value,
                error: error.message
              )
            end

            # A `TimeWithZone` is both a `time` and a `datetime`, so the type that was sent comes first.
            def converted?(value)
              types = Validators::TypeValidator

              !types.match?(@attribute_type, value) && types.match?(option_value, value)
            end

            def conversion_supported?(from_type, to_type)
              CONVERSIONS.dig(from_type, to_type).present?
            end
          end
        end
      end
    end
  end
end
