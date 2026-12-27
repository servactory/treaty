# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Tools
        # Checks whether an attribute can stand on a level, next to those that are there already. The attribute may come
        # from an entity, where it was declared on another level, so texts name the place where it is being added.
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
          # @param replaced [Base, nil] the attribute of the level whose place it takes
          def initialize(collection, attribute, replaced: nil)
            @collection = collection
            @attribute = attribute
            @others = collection.reject { |declared| declared.equal?(replaced) }
          end

          # @return [void]
          # @raise [Exceptions::Definition] if the attribute, or one inside of it, is nested too deep, if an array gets
          #   both `:_self` and other attributes, if `:_self` has an option or a `message:` that does nothing there, or
          #   if the name or the name in the result is taken
          def check!
            check_level!
            check_elements!
            check_options_of_self!
            check_message_of_group!
            check_name!
            check_target_names!
          end

          private

          # Counts the levels inside of the attribute too: one from an entity comes with all of them.
          def check_level!
            level = @collection.nesting_level + @attribute.depth
            max_level = Treaty::Engine.config.treaty.attribute_nesting_level
            return if level <= max_level

            reject!("treaty.attributes.errors.nesting_level_exceeded", level:, max_level:)
          end

          # In an array `:_self` stands alone, without other attributes next to it.
          def check_elements!
            return if !@collection.elements? || @others.empty?
            return if [@attribute, *@others].none? { |attribute| attribute.name == :_self }

            reject!("treaty.attributes.errors.array_elements_conflict", attribute: @collection.container.path)
          end

          # Concerns only `:_self`, which does not support every option.
          def check_options_of_self!
            supported = supported_options
            unsupported = @attribute.options.keys - supported
            return if unsupported.empty?

            reject!(
              "treaty.attributes.options.unsupported_for_self",
              attribute: @collection.path_to(:_self),
              unsupported: unsupported.join(", "),
              supported: supported.join(", ")
            )
          end

          # A group has no value of its own, only its attributes have. An element of an array has a value but no name,
          # and leaving it out would move the others.
          def supported_options
            all = Option::Registry.all_options
            conditionals = Option::Registry.conditionals.keys

            if @collection.group?(@attribute) then [:required, *conditionals]
            elsif @collection.elements? && @attribute.name == :_self then all - [:as, *conditionals]
            else all
            end
          end

          # An error about a required group names the attribute that is missing, never the group.
          def check_message_of_group!
            return if !@collection.group?(@attribute) || @attribute.options.dig(:required, :message).nil?

            reject!(
              "treaty.attributes.options.unknown_keys",
              option: :required,
              attribute: @collection.path_to(:_self),
              unknown: :message,
              known: :is
            )
          end

          # A name can stand on a level only once. Groups are left out: all of them are called `:_self`.
          def check_name!
            return if @collection.group?(@attribute)

            namesake = @others.find { |other| other.name == @attribute.name && !@collection.group?(other) }
            return if namesake.nil?

            reject!(
              "treaty.attributes.errors.already_declared",
              attribute: @collection.path_to(@attribute.name),
              location: namesake.location
            )
          end

          # Two attributes can share a name in the result only if both have a condition.
          def check_target_names!
            others = @others.flat_map { |other| @collection.fields_of(other) }

            @collection.fields_of(@attribute).product(others).each do |field, other|
              next if target_name_of(field) != target_name_of(other)

              reject_target_name!(field, other) unless conditional?(field) && conditional?(other)
            end
          end

          # The text names both attributes and the name that they share.
          def reject_target_name!(field, other)
            reject!(
              "treaty.attributes.errors.target_name_taken",
              other: @collection.path_to(other.first.name),
              attribute: @collection.path_to(field.first.name),
              name: target_name_of(field)
            )
          end

          # The name in the result, which `as:` can change.
          def target_name_of(field)
            field.first.option_orchestrator.target_name
          end

          # A field comes with the groups it stands in, and a condition of a group is a condition of its fields.
          def conditional?(field)
            field.flatten.any? { |attribute| attribute.option_orchestrator.conditional }
          end

          # Raises {Exceptions::Definition} with the text under the key.
          def reject!(key, **details)
            raise Treaty::Exceptions::Definition, I18n.t(key, **details)
          end
        end
      end
    end
  end
end
