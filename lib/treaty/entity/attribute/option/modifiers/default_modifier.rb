# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `default:` option: the value of an attribute that was not sent or is `nil`.
          #
          # An empty string, an empty array and `false` are values, the default does not replace them.
          #
          # A lambda gets no arguments and runs every time the default is needed. Use one for a value that differs from
          # request to request, such as the current time, and for an array or a hash: a constant is the same object in
          # all requests, so a service that changes it changes the default. Only a `Proc` is called, any other object
          # is the value itself.
          #
          # The default is applied after `transform:` and `cast:`, so write it in the type they give. It is not
          # checked, with two exceptions. For an object or an array it goes through the block, which fills in
          # the defaults inside, and one that does not match the block raises {Exceptions::Definition}. And `nil` does
          # not fill a required attribute, unless it has `computed:`; any other default does.
          #
          # A failed lambda raises {Exceptions::Execution}, because the client cannot fix it. In a request an exception
          # that has a status in Rails, such as `ActiveRecord::RecordNotFound`, raises {Exceptions::Rejection} with that
          # status.
          #
          # @example
          #   integer :page, default: 1
          #   string :starts_on, :optional, cast: :date, default: -> { Date.current }
          class DefaultModifier < Treaty::Entity::Attribute::Option::Base
            # Any value is allowed.
            #
            # @return [void]
            def validate_schema!; end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [Object] the default for `nil`, otherwise the value
            # @raise [Exceptions::Base] if the lambda fails
            def transform_value(value, scope)
              return value unless value.nil?
              return option_value unless option_value.is_a?(Proc)

              run(scope, "treaty.attributes.modifiers.default.execution_error", {})
            end

            # @param scope [Validation::Scope]
            # @return [Validation::Scope] the same place for the default itself: an error in it is the fault of
            #   the author of the contract
            def scope_for(scope)
              scope.with_fault(Treaty::Exceptions::Definition, "treaty.attributes.modifiers.default.attribute_error")
            end
          end
        end
      end
    end
  end
end
