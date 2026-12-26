# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        # One option of an attribute, such as `required:` or `cast:`.
        #
        # An option is written as a value or, to change the text of its error, as a hash of the value and `message:`.
        # In the hash the value is under `:is`, for `inclusion:` under `:in` and for `cast:` under `:to`.
        #
        # `message:` is a text or a lambda that returns one. The lambda names the arguments it needs:
        #
        # - `attribute` - the name of the attribute, a `Symbol`
        # - `value` - what was rejected; `transform:` and `computed:` do not pass it
        # - `expected_type` and `actual_type` - for the type, a `Symbol` and a `Class`
        # - `allowed_values` - for `in:`
        # - `format_name` - for `format:`
        # - `from` and `to` - for `cast:`, the names of the types
        # - `error` - for `cast:`, `transform:` and `computed:`, the text of the original exception. The usual texts
        #   leave it out, because the client should not see internal details
        #
        # If the lambda returns `nil` or fails, the usual text is used. The failure is logged and reported to
        # `Rails.error`. The usual texts are the keys of `treaty.attributes`, and a translation can use the same
        # names: `%{format_name}`.
        #
        # `as:` and `default:` accept `message:` but never use it.
        #
        # @example
        #   string :title, required: { is: true, message: "Enter a title" }
        #   string :status, in: {
        #     in: %w[draft published],
        #     message: ->(allowed_values:) { "Choose one of: #{allowed_values.to_sentence}" }
        #   }
        #
        #   # { "title": "Hello", "status": "archived" }
        #   # raises Validation: Choose one of: draft and published
        #
        # @abstract
        class Base
          # @param attribute_name [Symbol]
          # @param attribute_type [Symbol]
          # @param option_schema [Hash, nil] the value and `message:`, as {OptionNormalizer} returns them
          def initialize(attribute_name:, attribute_type:, option_schema:)
            @attribute_name = attribute_name
            @attribute_type = attribute_type
            @option_schema = option_schema
          end

          # Checks how the option is declared.
          #
          # @return [void]
          # @raise [Exceptions::Validation]
          def validate_schema!; end

          # Checks the value that the client or the service sent.
          #
          # @param value [Object]
          # @return [void]
          # @raise [Exceptions::Validation]
          def validate_value!(value); end

          # @param value [Object]
          # @param _root_data [Hash] all data of the request or of the response as it came
          # @return [Object] the value to use from here on, the same one if the option does not change values
          def transform_value(value, _root_data = {})
            value
          end

          # @return [Boolean] whether {#target_name} differs from the name in the contract
          def transforms_name?
            false
          end

          # @return [Symbol] the name of the attribute in the result
          def target_name
            @attribute_name
          end

          protected

          # @return [Symbol] the key of the value in the hash of the option
          def value_key
            :is
          end

          # @return [Boolean] whether the value of an option that takes `true` or `false` is `true`
          def option_enabled?
            return false if @option_schema.nil?
            return @option_schema if @option_schema.is_a?(TrueClass) || @option_schema.is_a?(FalseClass)

            @option_schema.fetch(value_key, false)
          end

          # @return [Object] the value of the option without `message:`
          def option_value
            return @option_schema unless @option_schema.is_a?(Hash)

            @option_schema.fetch(value_key, nil)
          end

          # @return [String, #call, nil] what is written in `message:`
          def custom_message
            return nil unless @option_schema.is_a?(Hash)

            @option_schema.fetch(:message, nil)
          end

          # Raises the error of the option with the text from `message:` or, without one, with the usual text.
          # Called inside `rescue`, it keeps the rescued exception as `cause`.
          #
          # @param key [String] the key of the usual text in the locale file
          # @param details [Hash] what `message:` and the usual text can use besides `attribute`
          # @raise [Exceptions::Validation]
          def reject!(key, **details)
            raise Treaty::Exceptions::Validation, rejection_text(key, details)
          end

          # Runs the lambda of the option through {Boundary}.
          #
          # @param key [String] the key of the text for a failed lambda
          # @param known [Hash] the arguments the lambda can ask for
          # @param refuse [Boolean] whether the client can fix the failure. Then it is {Exceptions::Validation}, except
          #   for an exception that has a status in Rails: without `message:` it keeps that status.
          # @return [Object] what the lambda returns
          # @raise [Exceptions::Base]
          def run(key, known, refuse: false)
            usual_text = ->(error:, **) { usual_text_for(key, { error: }) }
            refusal = lambda do |error, status|
              # Whether `message:` is written decides, not what it returns: a lambda that fails or returns `nil`
              # must not turn a refusal into a breakdown.
              rejection_text(key, { error: error.message }) if refuse && (custom_message || !status)
            end

            Treaty::Boundary.call(usual_text, refuse: refusal) { Treaty::Arguments.call(option_value, known) }
          end

          # @return [Boolean] whether the option is a hash with its value and `message:`
          def advanced_mode?
            @option_schema.is_a?(Hash) && @option_schema.key?(value_key)
          end

          # @return [Boolean]
          def simple_mode?
            !advanced_mode?
          end

          private

          def rejection_text(key, details)
            custom_text_for(details) || usual_text_for(key, details)
          end

          def custom_text_for(details)
            message = custom_message
            return message unless message.respond_to?(:call)

            Treaty::Arguments.call(message, { attribute: @attribute_name, **details })
          rescue StandardError => e
            text = usual_text_for("treaty.attributes.options.message_evaluation_error", { error: e.message })
            Treaty::Boundary.report(text, e)
            nil
          end

          def usual_text_for(key, details)
            I18n.t(key, attribute: @attribute_name.to_s, **details.transform_values { |detail| text_of(detail) })
          end

          # I18n calls whatever responds to `call`, so it gets only strings.
          def text_of(detail)
            case detail
            when Array then detail.join(", ")
            when Class then detail <= Hash ? "Hash" : detail.to_s
            else detail.to_s
            end
          end
        end
      end
    end
  end
end
