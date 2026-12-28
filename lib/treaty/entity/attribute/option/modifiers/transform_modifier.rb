# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `transform:` option: a lambda that gets the value and returns the one to use instead.
          #
          # The lambda takes `value:` and runs after all checks and before `cast:`. Its result is not checked and may be
          # of any type. It is not called for `nil`. It is called for an empty string, unless `cast:` turns that into
          # `nil`.
          #
          # On an object or an array it gets the value after the attributes of the block have been processed.
          #
          # If the lambda fails, the value does not suit it. In a request {Exceptions::Validation} is raised with
          # the original exception in `cause`. An exception that has a status in Rails, such as
          # `ActiveRecord::RecordNotFound`, raises {Exceptions::Rejection} with that status, unless the option has
          # a `message:`. In a response any failure is {Exceptions::Execution}.
          #
          # A result of `computed:` is not what the client sent. In a request {Exceptions::Execution} is then raised in
          # place of {Exceptions::Validation}, and an exception with a status is {Exceptions::Rejection} even if there
          # is a `message:`.
          #
          # The text of an exception that rejects a request goes to the log with the level `info`. Some methods quote
          # the value in it, `Integer(value)` for one, and `config.filter_parameters` does not hide it there. For
          # a secret value raise an exception with a text of your own, inside a `rescue` with `cause: nil`: the line
          # names the whole chain.
          #
          # @example
          #   string :title, transform: ->(value:) { value.strip }
          #   string :settings, transform: { is: ->(value:) { JSON.parse(value) }, message: "Send valid JSON" }
          #
          #   # { "title": " Hello ", "settings": "{}" }
          #   # the service receives { title: "Hello", settings: {} }
          #
          #   # { "title": "Hello", "settings": "{" }
          #   # raises Validation: Send valid JSON
          class TransformModifier < Treaty::Entity::Attribute::Option::Base
            # @return [void]
            # @raise [Exceptions::Definition] if the value does not respond to `call`
            def validate_schema!
              transform_lambda = option_value

              return if transform_lambda.respond_to?(:call)

              reject_declaration!(
                "treaty.attributes.modifiers.transform.invalid_type",
                type: transform_lambda.class.to_s
              )
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [Object, nil] what the lambda returns, `nil` for `nil`
            # @raise [Exceptions::Base] if the lambda fails
            def transform_value(value, scope)
              return value if value.nil?

              run(scope, "treaty.attributes.modifiers.transform.execution_error", { value: }, refuse: true)
            end
          end
        end
      end
    end
  end
end
