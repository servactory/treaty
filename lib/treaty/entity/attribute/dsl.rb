# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # Lets a class declare attributes and hand them down to its subclasses.
      #
      # @api private
      module DSL
        # @param base [Class] a class with the private class method `attribute_class`
        # @return [void]
        def self.included(base)
          base.extend(ClassMethods)
        end

        # A subclass starts with the attributes its parent has at that moment. What either of them declares later does
        # not change the other.
        #
        # @api private
        module ClassMethods
          include Types

          # @return [Collection]
          def collection_of_attributes
            @collection_of_attributes ||= Collection.new
          end

          private

          def inherited(subclass)
            super
            subclass.send(:inherit, collection_of_attributes)
          end

          def inherit(attributes)
            @inherited_attributes = attributes.each { |attribute| collection_of_attributes << attribute }.to_a
          end

          # An attribute takes the place of the inherited one with the same name. Groups have no names, so they add up.
          def declare(attribute)
            inherited = inherited_namesake_of(attribute)
            return super if inherited.nil?

            collection_of_attributes.replace(inherited, attribute)
          end

          def inherited_namesake_of(attribute)
            return if collection_of_attributes.group?(attribute)

            collection_of_attributes.find do |declared|
              declared.name == attribute.name &&
                !collection_of_attributes.group?(declared) &&
                @inherited_attributes&.include?(declared)
            end
          end
        end
      end
    end
  end
end
