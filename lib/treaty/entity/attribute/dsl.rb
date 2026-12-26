# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # Lets a class declare attributes and hand them down to its subclasses.
      #
      # The attributes stay on the class. If its file raises an error, Ruby keeps the class and, when it is needed
      # again, runs the whole file in it once more. So a name declared again on the same line is the same declaration,
      # not a repeated one, and the author sees the actual error every time. The price: in the root of an entity
      # `%i[a a].each { |name| string name }` is not an error, and of several groups `object :_self` declared on one
      # line with the same attributes only the last one stays, so such groups need different lines.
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
        # An attribute declared again takes the place of the inherited one, and a group `object :_self` is added to
        # the inherited ones. An attribute inside of an inherited group cannot be replaced: the same name next to
        # the group is an error, unless both have `if:` or `unless:`.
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
            previous = previous_declaration_of(attribute) || inherited_namesake_of(attribute)
            return super if previous.nil?

            collection_of_attributes.replace(previous, attribute)
          end

          # Several groups can come from one line, for example from a loop. Their attributes tell them apart.
          def previous_declaration_of(attribute)
            collection_of_attributes.find do |declared|
              declared.location == attribute.location && names_of(declared) == names_of(attribute)
            end
          end

          def names_of(attribute)
            collection_of_attributes.fields_of(attribute).map { |field, _groups| field.name }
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
