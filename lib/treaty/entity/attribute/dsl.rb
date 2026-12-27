# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # Lets a class declare attributes and hand them down to its subclasses.
      #
      # A name declared again on the same line is the same declaration, not a repeated one.
      # {Action::Versions::DSL} tells why. The price: in the root of an entity `%i[a a].each { |name| string name }`
      # is not an error, and of several groups `object :_self` declared on one line with the same attributes only
      # the last one stays, so such groups need different lines.
      module DSL
        # @api private
        # @param base [Class] a class with the private class method `attribute_class`
        # @return [void]
        def self.included(base)
          base.extend(ClassMethods)
        end

        # What is available in the class of an entity. {Entity::Base} tells what a subclass inherits.
        #
        # @api private
        module ClassMethods
          include Types

          # @return [Collection]
          def collection_of_attributes
            @collection_of_attributes ||= Collection.new
          end

          private

          # The subclass gets the attributes declared so far, and those declared later do not reach it.
          def inherited(subclass)
            super
            subclass.send(:inherit, collection_of_attributes)
          end

          # Adds the inherited attributes and remembers them: only they can be declared again on another line.
          def inherit(attributes)
            @inherited_attributes = attributes.each { |attribute| collection_of_attributes << attribute }.to_a
          end

          # Replaces the same declaration or an inherited namesake, otherwise adds the attribute.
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

          # For a group the names of its attributes, for any other attribute its own.
          def names_of(attribute)
            collection_of_attributes.fields_of(attribute).map { |field, _groups| field.name }
          end

          # `nil` if the class itself has declared the name: then a second declaration is an error.
          def inherited_namesake_of(attribute)
            # All groups are called `:_self`, and they add up.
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
