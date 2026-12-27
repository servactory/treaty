# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # The `in:` option: the value must be one of the list. `inclusion:` is another name for it.
          #
          # The list is an `Array` in which at least one value has the type of the attribute. Values are compared with
          # `==`, so for a `string` write strings, not symbols. `nil` is not checked, {RequiredValidator} decides about
          # it. An empty string is checked like any other value, unless `cast:` turns it into `nil`.
          #
          # The value is checked as it came, before `transform:` and `cast:`: `" draft "` is not `"draft"`. The usual
          # text shows both the list and the value.
          #
          # @example
          #   string :status, in: %w[draft published]
          #   integer :per_page, in: { in: [10, 50], message: "Choose 10 or 50" }
          #
          #   # { "status": "archived", "per_page": 10 }
          #   # raises Validation: Attribute 'status' must be one of: draft, published. Got: 'archived'
          #
          #   # { "status": "draft", "per_page": 20 }
          #   # raises Validation: Choose 10 or 50
          class InclusionValidator < Treaty::Entity::Attribute::Option::Base
            # @return [Symbol]
            def self.value_key
              :in
            end

            # @return [void]
            # @raise [Exceptions::Definition] if the list is not an `Array`, is empty or has no value of the type of
            #   the attribute
            def validate_schema!
              allowed_values = option_value

              unless allowed_values.is_a?(Array) && !allowed_values.empty?
                reject_declaration!("treaty.attributes.validators.inclusion.invalid_schema")
              end

              return if allowed_values.any? { |allowed| TypeValidator.possible?(@attribute_type, allowed) }

              reject_declaration!(
                "treaty.attributes.validators.inclusion.type_mismatch",
                type: @attribute_type,
                allowed: list_of_allowed
              )
            end

            # @param value [Object]
            # @return [void]
            # @raise [Exceptions::Definition] if the value is not in the list
            def validate_default!(value)
              return if option_value.include?(value)

              reject_declaration!(
                "treaty.attributes.modifiers.default.not_included",
                allowed: list_of_allowed,
                value: text_of(value)
              )
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the value is not in the list
            def validate_value!(value, scope)
              return if value.nil?

              allowed_values = option_value

              return if allowed_values.include?(value)

              reject!(scope, "treaty.attributes.validators.inclusion.not_included", value:, allowed_values:)
            end

            protected

            # @param details [Hash{Symbol => Object}]
            # @return [Hash{Symbol => Proc}]
            def texts_of(details)
              { **super, allowed_values: ->(*) { list_of_allowed } }
            end

            private

            # An array in the list is one of the values and keeps its brackets.
            def list_of_allowed
              option_value.map { |allowed| text_of(allowed) }.join(", ")
            end
          end
        end
      end
    end
  end
end
