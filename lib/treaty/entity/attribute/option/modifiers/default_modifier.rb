# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `default:` option: the value of an attribute that was not sent or is `nil`.
          #
          # An empty array and `false` are values, the default does not replace them. So is an empty string, unless
          # `cast:` turns it into `nil`.
          #
          # A lambda gets no arguments and runs every time the default is needed. Use one for a value that differs from
          # request to request, such as the current time. Only a `Proc` is called, any other object is the value itself.
          # A string, an array and a hash are copied every time, together with those inside them, so a service can
          # change what it gets. An object of any other class is the same in all requests.
          #
          # The default is applied after `transform:` and `cast:`, so write it in the type they give. It is not
          # checked, with two exceptions. For an object or an array it goes through the block, which fills in
          # the defaults inside, and one that does not match the block raises {Exceptions::Definition}. And `nil` does
          # not fill a required attribute, unless it has `computed:` or stands in an optional group, `object :_self`,
          # for which nothing was sent; any other default does.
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

            # @return [Boolean] whether the default is `nil` itself. What a lambda returns is known only after it runs.
            def nil_value?
              option_value.nil?
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [Object] the default for `nil`, otherwise the value
            # @raise [Exceptions::Base] if the lambda fails
            def transform_value(value, scope)
              return value unless value.nil?
              return copy_of(option_value) unless option_value.is_a?(Proc)

              run(scope, "treaty.attributes.modifiers.default.execution_error", {})
            end

            # @param scope [Validation::Scope]
            # @return [Validation::Scope] the same place for the default itself: an error in it is the fault of
            #   the author of the contract
            def scope_for(scope)
              scope.with_fault(Treaty::Exceptions::Definition, "treaty.attributes.modifiers.default.attribute_error")
            end

            private

            # `deep_dup` would also copy other objects, and a copy of a record is a new record without an id.
            def copy_of(value)
              case value
              when Hash then value.dup.transform_values! { |nested| copy_of(nested) }
              when Array then value.map { |nested| copy_of(nested) }
              when String then value.dup
              else value
              end
            end
          end
        end
      end
    end
  end
end
