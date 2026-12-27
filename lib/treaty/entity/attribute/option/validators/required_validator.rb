# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # The `required:` option: the attribute must be filled.
          #
          # `nil`, `""`, `[]` and `{}` are not filled. `" "`, `0` and `false` are, and so is an object of any other
          # class, even if its own `empty?` returns `true`.
          #
          # An attribute with `default:` or `computed:` does not have to be sent.
          #
          # `:required` is short for `required: true`, and `:optional` for `required: false`. Without either
          # an attribute is required in a `request` block and in an entity, and optional in a `response` block. A helper
          # can stand next to the option if both say the same: `:required, required: { is: true, message: "Enter it" }`.
          #
          # @example
          #   string :title, required: { is: true, message: "Enter a title" }
          #   string :subtitle, :optional
          #
          #   # { "title": "" }
          #   # raises Validation: Enter a title
          class RequiredValidator < Treaty::Entity::Attribute::Option::Base
            # @return [void]
            # @raise [Exceptions::Definition] if the value is not `true` or `false`, or if there is only a `message:`
            def validate_schema!
              value = option_value

              return if [true, false].include?(value)

              reject_declaration!("treaty.attributes.validators.required.value_missing") if value.is_a?(Hash)

              reject_declaration!("treaty.attributes.validators.required.invalid_type", type: value.class.to_s)
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the attribute is required and the value is not filled
            def validate_value!(value, scope)
              return unless required?
              return if present?(value)

              reject!(scope, "treaty.attributes.validators.required.blank", value:)
            end

            # @return [Boolean]
            def required?
              option_value == true
            end

            private

            # Unlike `present?` of Rails, it is `true` for `false` and `" "`.
            def present?(value)
              case value
              when nil then false
              when String, Array, Hash then !value.empty?
              else true
              end
            end
          end
        end
      end
    end
  end
end
