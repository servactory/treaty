# frozen_string_literal: true

module Treaty
  module Action
    module Response
      # The `response` of one version: its status and `self` in its block. Blocks and entities add their attributes to
      # the same level, and the entities do not change.
      #
      # @api private
      class Factory
        include Treaty::Entity::Attribute::DSL::Types

        # @return [Integer, Symbol] the status as it is written in the contract
        attr_reader :status

        # @return [Treaty::Entity::Attribute::Collection]
        attr_reader :collection_of_attributes

        # @param status [Integer, Symbol]
        def initialize(status)
          @status = status
          @collection_of_attributes = Treaty::Entity::Attribute::Collection.new
        end

        private

        def attribute_class
          Attribute::Attribute
        end

        def reject_entity_class!(**details)
          raise Treaty::Exceptions::Definition, I18n.t("treaty.response.factory.invalid_entity_class", **details)
        end
      end
    end
  end
end
