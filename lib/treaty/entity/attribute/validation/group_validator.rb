# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Checks the attributes of a group, `object :_self` outside of an array. They stand where the group does, so
        # an error names the attribute and never the group.
        #
        # An optional group does not require its attributes if none of them was sent.
        #
        # @api private
        class GroupValidator
          # @param attribute [Attribute::Base]
          def initialize(attribute)
            @attribute = attribute
            @conditional = attribute.option_orchestrator.conditional
            @block = attribute.collection_of_attributes.validator
          end

          # @param (see AttributeValidator#validate!)
          # @return [void]
          # @raise [Exceptions::Base]
          def validate!(scope)
            return scope.validation.defer(self, scope) if @conditional

            validate_fields!(scope)
          end

          # @param (see AttributeValidator#validate_deferred!)
          # @return [void]
          # @raise [Exceptions::Base]
          def validate_deferred!(scope)
            validate_fields!(scope) if scope.included?(@attribute)
          end

          private

          def validate_fields!(scope)
            @block.validate!(scope) unless @attribute.optional? && empty?(scope)
          end

          def empty?(scope)
            @attribute.collection_of_attributes.fields.all? do |field, _groups|
              scope.read(field).equal?(Scope::MISSING)
            end
          end
        end
      end
    end
  end
end
