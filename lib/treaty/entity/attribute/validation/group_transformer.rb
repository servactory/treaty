# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Puts the attributes of a group, `object :_self` outside of an array, next to the attributes around it.
        #
        # @api private
        class GroupTransformer
          # @param attribute [Attribute::Base]
          def initialize(attribute)
            @attribute = attribute
            @block = attribute.collection_of_attributes.transformer
          end

          # @param (see AttributeTransformer#transform)
          # @return [void]
          # @raise [Exceptions::Base]
          def transform(scope, result)
            @block.transform(scope, result) if scope.included?(@attribute)
          end
        end
      end
    end
  end
end
