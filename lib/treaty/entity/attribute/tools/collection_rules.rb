# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Tools
        # Checks whether an attribute can stand on a level. The attribute may come from an entity, where it was declared
        # on another level.
        #
        # @api private
        class CollectionRules
          # @param (see #initialize)
          # @return (see #check!)
          # @raise (see #check!)
          def self.check!(...)
            new(...).check!
          end

          # @param collection [Collection] the level
          # @param attribute [Base] the attribute to be added to it
          def initialize(collection, attribute)
            @collection = collection
            @attribute = attribute
          end

          # @return [void]
          # @raise [Exceptions::Definition] if the attribute, or one inside of it, is nested too deep
          def check!
            level = @collection.nesting_level + @attribute.depth
            max_level = Treaty::Engine.config.treaty.attribute_nesting_level
            return if level <= max_level

            raise Treaty::Exceptions::Definition,
                  I18n.t("treaty.attributes.errors.nesting_level_exceeded", level:, max_level:)
          end
        end
      end
    end
  end
end
