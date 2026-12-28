# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # Runs the block of an `object` or an `array`: `self` in the block is the builder. The attributes inside are of
      # the same class as the one around them, so they have the same rule about being required.
      #
      # @api private
      class Builder
        include DSL::Types

        # @return [Collection] where the block puts its attributes
        attr_reader :collection_of_attributes

        # @param attribute [Base] the attribute whose block it is
        def initialize(attribute)
          @attribute_class = attribute.class
          @collection_of_attributes = attribute.collection_of_attributes
          @attribute_declared = false
          @entity_used = false
        end

        # @param (see DSL::Types#attribute)
        # @return [void]
        # @raise [Exceptions::Definition] if `use_entity` is in the same block
        def attribute(name, type, *helpers, **options, &block)
          if @entity_used
            raise Treaty::Exceptions::Definition, I18n.t("treaty.attributes.builder.attributes_after_use_entity")
          end

          @attribute_declared = true
          super
        end

        # @param (see DSL::Types#use_entity)
        # @return [void]
        # @raise [Exceptions::Definition] if there is an attribute in the same block
        def use_entity(entity_class)
          if @attribute_declared
            raise Treaty::Exceptions::Definition, I18n.t("treaty.attributes.builder.use_entity_after_attributes")
          end

          @entity_used = true
          super
        end

        private

        # The class of the attribute whose block it is: those inside get the same one.
        attr_reader :attribute_class
      end
    end
  end
end
