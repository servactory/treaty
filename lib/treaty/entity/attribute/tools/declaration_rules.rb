# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Tools
        # Checks an attribute as its author wrote it. Later these mistakes cannot be seen: {OptionNormalizer} gives all
        # options their full names and one form, `:required` and `:optional` become the option `required:`, and the
        # block of a scalar type does not run.
        #
        # @api private
        class DeclarationRules
          # @param (see #initialize)
          # @return (see #check!)
          # @raise (see #check!)
          def self.check!(...)
            new(...).check!
          end

          # @param path [String] the name with everything around it, for texts
          # @param name [Object]
          # @param type [Object]
          # @param declaration [Hash] `helpers:`, `options:` and `block:`, each as it was written
          def initialize(path:, name:, type:, **declaration)
            @path = path
            @name = name
            @type = type
            @helpers, @options, @block = declaration.fetch_values(:helpers, :options, :block)
          end

          # @return [void]
          # @raise [Exceptions::Definition] if the name is not a `Symbol`, if the type takes no block, if there is no
          #   such helper, if the attribute is both required and optional, if an option is written under both of its
          #   names, or if the hash of an option has a wrong key
          def check!
            check_name!
            check_block!
            check_helpers!
            check_required!
            check_names_of_options!
            @options.each { |key, value| check_keys!(key, value) }
          end

          private

          # Only a symbol is accepted, not a string.
          def check_name!
            return if @name.is_a?(Symbol)

            reject!("treaty.attributes.errors.invalid_name", type: @name.class.to_s, value: @name.inspect)
          end

          # Only an `object` and an `array` can have a block.
          def check_block!
            types = Option::Validators::TypeValidator::ALLOWED_TYPES
            nested_types = %i[object array]
            # An unknown type has an error of its own.
            return if @block.nil? || !(types - nested_types).include?(@type)

            reject!("treaty.attributes.errors.block_not_supported", type: @type, allowed: nested_types.join(", "))
          end

          # Only `:required` and `:optional` can stand before the options.
          def check_helpers!
            unknown = @helpers.reject { |helper| HelperMapper.helper?(helper) }
            return if unknown.empty?

            reject!(
              "treaty.attributes.options.unknown_helpers",
              unknown: unknown.map(&:inspect).join(", "),
              known: HelperMapper::HELPER_MAPPINGS.keys.map(&:inspect).join(", ")
            )
          end

          # A helper and the option `required:` can stand together if they say the same.
          def check_required!
            written = @options[:required]
            written = written[:is] if written.is_a?(Hash)
            values = [*@helpers.map { |helper| HelperMapper.map([helper])[:required] }, written]
            return unless values.include?(true) && values.include?(false)

            reject!("treaty.attributes.validators.required.conflict")
          end

          # Finds `in:` next to `inclusion:`, which are one option.
          def check_names_of_options!
            same = @options.keys.group_by { |key| OptionNormalizer.option_name(key) }.values.find(&:many?)
            return if same.nil?

            reject!("treaty.attributes.options.same_option", names: same.map { |key| "'#{key}'" }.join(" and "))
          end

          # Finds a wrong key in the hash of an option, such as `required: { is: true, text: "Enter it" }`.
          def check_keys!(key, value)
            known = OptionNormalizer.keys_of(key)
            # An unknown option has an error of its own, and the value of `default:` can be a hash with any keys.
            return if known.nil? || key == :default || !value.is_a?(Hash)

            unknown = value.keys - known
            return if unknown.empty?

            reject!(
              "treaty.attributes.options.unknown_keys",
              option: OptionNormalizer.option_name(key),
              unknown: unknown.map { |name| text_of(name) }.join(", "),
              known: known.join(", ")
            )
          end

          # Without quotes the string "message" would look like the known key.
          def text_of(key)
            key.is_a?(Symbol) ? key.name : key.inspect
          end

          # Raises {Exceptions::Definition} with the text under the key, which can name the attribute.
          def reject!(key, **details)
            raise Treaty::Exceptions::Definition, I18n.t(key, attribute: @path, **details)
          end
        end
      end
    end
  end
end
