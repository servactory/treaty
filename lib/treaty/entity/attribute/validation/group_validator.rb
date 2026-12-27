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
          class << self
            # @param group [Attribute::Base]
            # @param scope [Scope] the place where the group stands
            # @return [Boolean] whether the group is optional and none of its attributes was sent
            def skips?(group, scope)
              group.optional? && group.collection_of_attributes.fields.none? { |field, _groups| scope.sent?(field) }
            end

            # The second pass asks this about a `default:` that turned out to be `nil`.
            #
            # @param attribute [Attribute::Base]
            # @param scope [Scope] the place where the attribute stands
            # @return [Boolean] whether the attribute is in a group that {.skips?} is true for. The same attribute can
            #   be in several groups, and one whose condition is not met says nothing about it.
            def skips_attribute?(attribute, scope)
              scope.collection.fields.any? do |field, groups|
                field.equal?(attribute) &&
                  groups.all? { |group| scope.included?(group) } &&
                  groups.any? { |group| skips?(group, scope) }
              end
            end
          end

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

          # The attributes of a group that {.skips?} is true for are not checked, required ones included.
          def validate_fields!(scope)
            @block.validate!(scope) unless self.class.skips?(@attribute, scope)
          end
        end
      end
    end
  end
end
