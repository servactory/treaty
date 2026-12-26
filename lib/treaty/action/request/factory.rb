# frozen_string_literal: true

module Treaty
  module Action
    module Request
      # The `request` of one version: `self` in its block. Blocks and entities add their attributes to the same level,
      # and the entities do not change.
      #
      # @api private
      class Factory
        include Treaty::Entity::Attribute::DSL::Types

        # @return [Treaty::Entity::Attribute::Collection]
        attr_reader :collection_of_attributes

        def initialize
          @collection_of_attributes = Treaty::Entity::Attribute::Collection.new
        end

        private

        def attribute_class
          Attribute::Attribute
        end

        def reject_entity_class!(**details)
          raise Treaty::Exceptions::Definition, I18n.t("treaty.request.factory.invalid_entity_class", **details)
        end
      end
    end
  end
end
