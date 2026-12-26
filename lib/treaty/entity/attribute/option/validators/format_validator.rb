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
          # - `:date` - ISO 8601, such as `2025-01-15`; a time after the date is allowed
          # - `:datetime` - ISO 8601, such as `2025-01-15T10:30:00Z`, or with a space instead of `T`; the time may be
          #   left out
          # - `:time` - `10:30`, `10:30:00` or `10:30 AM`, or the same as for `:datetime`
          # - `:duration` - ISO 8601, such as `PT1H30M`; `1 hour` is not accepted
          # - `:boolean` - `true`, `false`, `1` or `0`, in upper or lower case
          #
          # The format is checked before `transform:` and `cast:`, and the value stays a string unless `cast:`
          # converts it. `nil` and an empty string are not checked, {RequiredValidator} decides about them.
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
                rescue ActiveSupport::Duration::ISO8601Parser::ParsingError
                  false
                end
              },
              date: {
                pattern: nil,
                validator: ->(value) { iso8601?(:date, value) }
              },
              datetime: {
                pattern: nil,
                validator: ->(value) { iso8601?(:datetime, value) }
              },
              time: {
                pattern: nil,
                validator: ->(value) { iso8601?(:time, value) }
              },
              boolean: {
                pattern: BOOLEAN_PATTERN,
                validator: nil
              }
            }.freeze

            class << self
              private

              def iso8601?(kind, value)
                Tools::Iso8601.public_send(kind, value)
                true
              rescue ArgumentError
                false
              end
            end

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
                      format_name: format_name.to_s,
                      allowed: formats.keys.join(", ")
                    )
            end

            # @param value [String]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the value has another format
            def validate_value!(value, scope)
              return if value.nil? || value.empty?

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
