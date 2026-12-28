# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Checks the attributes of one level: of the root, of an object or of a group.
        #
        # @api private
        class NestedObjectValidator
          # @param collection [Collection]
          def initialize(collection)
            @validators = collection.map do |attribute|
              collection.group?(attribute) ? GroupValidator.new(attribute) : AttributeValidator.new(attribute)
            end
          end

          # @param scope [Scope]
          # @return [void]
          # @raise [Exceptions::Base]
          def validate!(scope)
            @validators.each { |validator| validator.validate!(scope) }
          end
        end
      end
    end
  end
end
