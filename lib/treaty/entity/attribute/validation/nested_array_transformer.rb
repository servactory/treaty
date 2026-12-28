# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Builds an array from its elements.
        #
        # @api private
        class NestedArrayTransformer
          # @param collection [Collection]
          def initialize(collection)
            element = collection.element
            @element = AttributeTransformer.new(element) if element
            @block = NestedObjectTransformer.new(collection) unless element
          end

          # @param scopes [Array<Scope>] the places of the elements
          # @return [Array] a new array
          # @raise [Exceptions::Base]
          def transform(scopes)
            scopes.map { |scope| @element ? @element.value_for(scope) : @block.transform(scope) }
          end
        end
      end
    end
  end
end
