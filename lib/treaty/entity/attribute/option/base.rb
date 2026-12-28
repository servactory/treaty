# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        # One option of an attribute, such as `required:` or `cast:`.
        #
        # An option is written as a value or, to change the text of its error, as a hash of the value and `message:`.
        # In the hash the value is under `:is`, for `inclusion:` under `:in` and for `cast:` under `:to`. Any other key
        # is an error, except in `default:`: there the hash is the value itself.
        #
        # `message:` is a text or a lambda that returns one. The lambda names the arguments it needs:
        #
        # - `attribute` - the name of the attribute, a `Symbol`
        # - `value` - what was rejected; `transform:` and `computed:` do not pass it
        # - `expected_type` and `actual_type` - for the type. The first is the type of the attribute, a `Symbol`, or
        #   the class or the module that `type:` names, except `Hash`. The second is the class of the value
        # - `allowed_values` - for `in:`
        # - `format_name` - for `format:`
        # - `from` and `to` - for `cast:`, the names of the types
        # - `error` - for `cast:`, `transform:` and `computed:`, the text of the original exception. The usual texts
        #   leave it out, because the client should not see internal details
        #
        # Inside of an array the place stands in front of the text: `Error in array 'rows' at index 1: Enter a title`.
        #
        # If the lambda returns `nil` or fails, the usual text is used. The failure is logged and reported to
        # `Rails.error`. The usual texts are the keys of `treaty.attributes`, and a translation can use the same
        # names: `%{format_name}`. There `%{attribute}` is the whole path, such as `post.tags[1]`.
        #
        # What the client sent is rejected with {Exceptions::Validation}. For what the service returned the same text
        # is raised as {Exceptions::Execution}, together with the class and the version of the contract and, if an
        # exception has led to the error, with that exception.
        #
        # The order in which options are written does not matter. First `if:` and `unless:` decide whether the attribute
        # takes part. Then the value is checked by its type, `required:`, `in:` and `format:`, and only after that it
        # goes through `transform:`, `cast:`, `default:` and `as:`. An attribute with `computed:` is not checked and
        # starts with what the lambda returns.
        #
        # `as:`, `default:`, `if:` and `unless:` accept `message:` but never use it.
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
          # @return [Symbol] the key of the value in the hash of the option
          def self.value_key
            :is
          end

          # @param attribute_name [Symbol]
          # @param attribute_path [String] the name with everything around it, such as `post.tags[]`. It stands in
          #   errors of the declaration. In the data the same attribute can have another path, {Validation::Scope}
          #   knows it.
          # @param attribute_type [Symbol]
          # @param option_schema [Hash, nil] the value and `message:`, as {OptionNormalizer} returns them
          def initialize(attribute_name:, attribute_path:, attribute_type:, option_schema:)
            @attribute_name = attribute_name
            @attribute_path = attribute_path
            @attribute_type = attribute_type
            @option_schema = option_schema
            @value_key = self.class.value_key
          end

          # Checks how the option is declared. It is called once, while the contract is being loaded.
          #
          # @return [void]
          # @raise [Exceptions::Definition]
          def validate_schema!; end

          # Checks whether a constant `default:` of the same attribute suits this option. It is called once, after
          # {#validate_schema!} of all options. {OptionOrchestrator} knows which options the default has to suit.
          #
          # @param value [Object] never `nil` and never a lambda
          # @return [void]
          # @raise [Exceptions::Definition]
          def validate_default!(value); end

          # Checks what was sent for the attribute.
          #
          # @param value [Object]
          # @param scope [Validation::Scope] the place where the attribute stands
          # @return [void]
          # @raise [Exceptions::Base] what {Validation::Fault} of the place says
          def validate_value!(value, scope); end

          # @param value [Object]
          # @param _scope [Validation::Scope] the place where the attribute stands
          # @return [Object] the value to use from here on, the same one if the option does not change values
          # @raise [Exceptions::Base]
          def transform_value(value, _scope)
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

          # @return [Symbol] see {.value_key}
          attr_reader :value_key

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

          # Raises the error of a wrong declaration. Its text does not depend on `message:`, which is for the client.
          #
          # @param key [String] the key of the text in the locale file
          # @param details [Hash{Symbol => String, Symbol}] what the text can use besides `attribute`. I18n calls
          #   anything that responds to `call`, so an object of the application must not get here.
          # @raise [Exceptions::Definition]
          def reject_declaration!(key, **details)
            raise Treaty::Exceptions::Definition, I18n.t(key, attribute: @attribute_path, **details)
          end

          # Raises the error of the option with the text from `message:` or, without one, with the usual text.
          #
          # @param scope [Validation::Scope]
          # @param key [String] the key of the usual text in the locale file
          # @param cause [Exception, nil] the rescued exception, see {Validation::Fault#reject!}
          # @param details [Hash] what `message:` and the usual text can use besides `attribute`
          # @raise [Exceptions::Base] what {Validation::Fault} of the place says
          def reject!(scope, key, cause: nil, **details)
            scope.fault.reject!(rejection_text(scope, key, details), cause)
          end

          # Runs the lambda of the option through {Boundary}.
          #
          # @param scope [Validation::Scope]
          # @param key [String] the key of the text for a failed lambda
          # @param known [Hash, Validation::Inputs] the arguments the lambda can ask for
          # @param refuse [Boolean] whether the value the client sent is to blame for the failure. Then it is
          #   {Exceptions::Validation}, except for an exception that has a status in Rails: without `message:` it keeps
          #   that status. A value the client did not send is never the fault of the client.
          # @return [Object] what the lambda returns
          # @raise [Exceptions::Base]
          def run(scope, key, known, refuse: false)
            fault = scope.fault
            refusal = lambda do |error, status|
              # Whether `message:` is written decides, not what it returns: a lambda that fails or returns `nil`
              # must not turn a refusal into a breakdown.
              rejection_text(scope, key, { error: error.message }) if custom_message || !status
            end

            Treaty::Boundary.call(
              failure_text(scope, key, custom: refuse && !fault.client?),
              refusal: fault.refusal?,
              refuse: (refusal if refuse && fault.client?)
            ) { Treaty::Arguments.call(option_value, known) }
          end

          # Prepares the details of an error for the usual text. A subclass redefines it to show a detail its own way.
          #
          # I18n calls a lambda only if the text shows its name. So `to_s` of a rejected value does not run, and
          # cannot fail, unless a text or a translation contains `%{value}`.
          #
          # @param details [Hash{Symbol => Object}] see {#reject!}
          # @return [Hash{Symbol => Proc}] lambdas that return the texts, under the same names
          def texts_of(details)
            details.transform_values { |detail| ->(*) { text_of(detail) } }
          end

          # @param detail [Object]
          # @return [String] the text of the value in UTF-8, `Hash` for the class of any hash
          def text_of(detail)
            detail.is_a?(Class) && detail <= Hash ? "Hash" : Treaty::Text.utf8(detail)
          end

          private

          # The log gets this text too. If the client is refused, it is the usual one: it names the attribute.
          # No text of an option names the exception, because the client can get the same text. It is added here.
          def failure_text(scope, key, custom:)
            lambda do |exception:, error:|
              text = custom ? rejection_text(scope, key, { error: }) : usual_text_for(scope, key, { error: })

              Treaty::Boundary.append(scope.fault.text(text), exception)
            end
          end

          # The text from `message:` has no path, so {Validation::Scope#locate} adds the element of an array.
          def rejection_text(scope, key, details)
            text = custom_text_for(scope, details)

            text ? scope.locate(text) : usual_text_for(scope, key, details)
          end

          # `nil` without `message:` and if its lambda fails or returns `nil`: then the usual text is used.
          def custom_text_for(scope, details)
            message = custom_message
            if message.respond_to?(:call)
              message = Treaty::Arguments.call(message, { attribute: @attribute_name, **details })
            end
            return unless message

            # The text may become a part of another one, and I18n calls whatever responds to `call`.
            Treaty::Text.utf8(message)
          rescue StandardError => e
            text = usual_text_for(scope, "treaty.attributes.options.message_evaluation_error", { error: e.message })
            Treaty::Boundary.report(text, e)
            nil
          end

          # The text from the locale file with the whole path of the attribute.
          def usual_text_for(scope, key, details)
            I18n.t(
              key,
              attribute: scope.path_to(@attribute_name),
              **texts_of(details)
            )
          end
        end
      end
    end
  end
end
