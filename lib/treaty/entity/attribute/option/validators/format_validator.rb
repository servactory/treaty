# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # The `format:` option of a `string` attribute. The value must be written in one of these formats:
          #
          # - `:uuid` - a UUID of any version, in upper or lower case
          # - `:email` - an address that an HTML email field accepts; `ann@localhost` is one
          # - `:password` - 8 to 16 characters, among them a digit and a lowercase and an uppercase Latin letter
          # - `:date` - what `Date.parse` reads, such as `2025-01-15`
          # - `:datetime` - what `DateTime.parse` reads, such as `2025-01-15T10:30:00Z`
          # - `:time` - what `Time.parse` reads, such as `10:30`, `10:30:00` or `10:30 AM`
          # - `:duration` - ISO 8601, such as `PT1H30M`; `1 hour` is not accepted
          # - `:boolean` - `true`, `false`, `1` or `0`, in upper or lower case
          #
          # The format is checked before `transform:` and `cast:`, and the value stays a string unless `cast:`
          # converts it. `nil` and a string that is empty or has only spaces are not checked, {RequiredValidator}
          # decides about them.
          #
          # @example
          #   string :email, format: :email
          #   string :starts_on, format: :date, cast: :date
          #   string :contact, format: { is: :email, message: "Enter an email address" }
          #
          #   # { "email": "ann", "starts_on": "2025-01-15", "contact": "ann@example.com" }
          #   # raises Validation: Attribute 'email' has invalid email format
          class FormatValidator < Treaty::Entity::Attribute::Option::Base
            UUID_PATTERN = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

            PASSWORD_PATTERN = /\A(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z]).{8,16}\z/

            BOOLEAN_PATTERN = /\A(true|false|0|1)\z/i

            # A value has the format if it matches the `pattern` or the `validator` returns `true` for it.
            DEFAULT_FORMATS = {
              uuid: {
                pattern: UUID_PATTERN,
                validator: nil
              },
              email: {
                pattern: URI::MailTo::EMAIL_REGEXP,
                validator: nil
              },
              password: {
                pattern: PASSWORD_PATTERN,
                validator: nil
              },
              duration: {
                pattern: nil,
                validator: lambda do |value|
                  ActiveSupport::Duration.parse(value)
                  true
                rescue StandardError
                  false
                end
              },
              date: {
                pattern: nil,
                validator: lambda do |value|
                  Date.parse(value)
                  true
                rescue ArgumentError, TypeError
                  false
                end
              },
              datetime: {
                pattern: nil,
                validator: lambda do |value|
                  DateTime.parse(value)
                  true
                rescue ArgumentError, TypeError
                  false
                end
              },
              time: {
                pattern: nil,
                validator: lambda do |value|
                  Time.parse(value)
                  true
                rescue ArgumentError, TypeError
                  false
                end
              },
              boolean: {
                pattern: BOOLEAN_PATTERN,
                validator: nil
              }
            }.freeze

            # @return [void]
            # @raise [Exceptions::Validation] if the attribute is not a `string` or there is no such format
            def validate_schema! # rubocop:disable Metrics/MethodLength
              unless @attribute_type == :string
                raise Treaty::Exceptions::Validation,
                      I18n.t(
                        "treaty.attributes.validators.format.type_mismatch",
                        attribute: @attribute_name,
                        type: @attribute_type
                      )
              end

              format_name = option_value

              return if formats.key?(format_name)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.validators.format.unknown_format",
                      attribute: @attribute_name,
                      format_name:,
                      allowed: formats.keys.join(", ")
                    )
            end

            # @param value [String]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the value has another format
            def validate_value!(value, scope)
              return if value.to_s.strip.empty?

              format_name = option_value

              return if match?(formats.fetch(format_name), value)

              reject!(scope, "treaty.attributes.validators.format.mismatch", value:, format_name:)
            end

            private

            def match?(format, value)
              pattern, validator = format.values_at(:pattern, :validator)

              (pattern && value.match?(pattern)) || validator&.call(value)
            end

            def formats
              DEFAULT_FORMATS
            end
          end
        end
      end
    end
  end
end
