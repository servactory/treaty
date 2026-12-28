# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Tools
        # Checks an attribute after its block has run: an `object` and an `array` must have attributes. Without them it
        # is not known what may pass, and the author has most likely forgotten the block.
        #
        # An object with `type: Hash` needs no attributes: the author says that any hash is accepted.
        #
        # @api private
        class AttributeRules
          # @param (see #initialize)
          # @return (see #check!)
          # @raise (see #check!)
          def self.check!(...)
            new(...).check!
          end

          # @param attribute [Base]
          # @param level [Collection] where the attribute is declared
          def initialize(attribute, level)
            @attribute = attribute
            @level = level
          end

          # @return [void]
          # @raise [Exceptions::Definition] if the attributes are missing
          def check!
            return if !@attribute.object_or_array? || @attribute.nested?
            return reject!("treaty.attributes.errors.self_fields_missing") if @level.group?(@attribute)
            return reject!("treaty.attributes.errors.array_elements_missing") if @attribute.array?
            return if @attribute.option_orchestrator.type.object_class == Hash

            reject!("treaty.attributes.errors.object_fields_missing")
          end

          private

          # Raises {Exceptions::Definition} with the text under the key, which can name the attribute.
          def reject!(key)
            raise Treaty::Exceptions::Definition,
                  I18n.t(key, attribute: @attribute.path, name: @attribute.name.to_s)
          end
        end
      end
    end
  end
end
