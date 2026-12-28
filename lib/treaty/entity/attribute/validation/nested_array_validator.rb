# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Checks the elements of an array. They are declared with `:_self` or, if they are objects, simply by their
        # attributes.
        #
        # @api private
        class NestedArrayValidator
          # @param collection [Collection]
          def initialize(collection)
            element = collection.element
            @element = AttributeValidator.new(element) if element
            @block = NestedObjectValidator.new(collection) unless element
          end

          # @param scopes [Array<Scope>] the places of the elements
          # @return [void]
          # @raise [Exceptions::Base]
          def validate!(scopes)
            scopes.each { |scope| @element ? @element.validate_value!(scope) : validate_object!(scope) }
          end

          private

          # Without `:_self` an element has no option to check its type, so it is checked here.
          def validate_object!(scope)
            reject!(scope) unless scope.object?(scope.value)

            @block.validate!(scope)
          end

          # The text names the element by its path, such as `rows[1]`.
          def reject!(scope)
            scope.fault.reject!(
              I18n.t(
                "treaty.attributes.validators.type.mismatch.object",
                attribute: scope.path,
                actual_type: scope.value.class.to_s
              )
            )
          end
        end
      end
    end
  end
end
