# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # The `in:` option: the value must be one of the list. `inclusion:` is another name for it.
          #
          # The list is an `Array` with at least one element. Values are compared with `==`, so for a `string` write
          # strings, not symbols. `nil` is not checked, {RequiredValidator} decides about it. An empty string is checked
          # like any other value, unless `cast:` turns it into `nil`.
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
            # @return [void]
            # @raise [Exceptions::Validation] if the list is not an `Array` or is empty
            def validate_schema!
              allowed_values = option_value

              return if allowed_values.is_a?(Array) && !allowed_values.empty?

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.validators.inclusion.invalid_schema",
                      attribute: @attribute_name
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

            # @return [Symbol]
            def value_key
              :in
            end

            private

            # The usual text lists the values. An array in the list is one of them and keeps its brackets.
            def texts_of(details)
              { **super, allowed_values: ->(*) { option_value.map { |allowed| text_of(allowed) }.join(", ") } }
            end
          end
        end
      end
    end
  end
end
